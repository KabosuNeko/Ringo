pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// The clipboard history kept by cliphist.
Singleton {
  id: root

  readonly property string cacheDir: Quickshell.env("HOME") + "/.cache/ringo-shell/cliphist-imgs"

  // clip-store.sh drops what is copied while this file exists; a logout removes it
  readonly property string pauseFile: (Quickshell.env("XDG_RUNTIME_DIR") || "/tmp") + "/ringo-clipboard-paused"
  property bool paused: false
  function setPaused(on: bool): void {
    Quickshell.execDetached(on ? ["touch", pauseFile] : ["rm", "-f", pauseFile])
  }
  FileView {
    path: root.pauseFile
    watchChanges: true
    printErrors: false
    onFileChanged: reload()
    onLoaded: root.paused = true
    onLoadFailed: root.paused = false
  }

  property var entries: [] // [{ id, label, isImage }], newest first
  property string searchQuery: ""
  readonly property var filtered: {
    const q = searchQuery.trim() === "" ? "" : searchQuery.toLowerCase()
    return q === "" ? entries : entries.filter(e => e.label.toLowerCase().includes(q))
  }
  readonly property int count: filtered.length
  readonly property int totalCount: entries.length

  property var images: ({}) // id -> file, once decoded
  property var wanted: []

  readonly property alias loading: lister.running
  function refresh(): void { lister.running = true }

  function get(index: int): var { return filtered[index] ?? null }

  // cliphist only looks at the id before the tab
  function pipe(id: string, commands: string): list<string> {
    return ["sh", "-c", `printf '%s\\t\\n' "$1" | ` + commands, "sh", id, cacheDir]
  }

  function copyItem(index: int): void {
    const entry = get(index)
    if (entry) Quickshell.execDetached(pipe(entry.id, "cliphist decode | wl-copy"))
  }

  function deleteById(id: string): void {
    Quickshell.execDetached(pipe(id, `cliphist delete; rm -f "$2/$1.png"`))
    entries = entries.filter(e => e.id !== id)
  }

  function clearAll(): void {
    Quickshell.execDetached(["sh", "-c", `cliphist wipe; rm -f "$1"/*.png`, "sh", cacheDir])
    entries = []
    images = {}
  }

  // For a key: the first press arms it, a second within two seconds clears. Returns whether it cleared.
  readonly property alias wipeArmed: armed.running
  Timer { id: armed; interval: 2000 }
  function wipe(): bool {
    if (!armed.running) {
      armed.start()
      return false
    }
    armed.stop()
    clearAll()
    return true
  }

  // Rows ask for their image when they come into view.
  function decode(id: string): void {
    if (images[id] || wanted.includes(id)) return
    wanted.push(id)
    decodeNext()
  }

  function decodeNext(): void {
    if (decoder.running || pruner.running || wanted.length === 0) return
    decoder.entryId = wanted[0]
    decoder.running = true
  }

  Process {
    id: lister
    command: ["cliphist", "list"]
    stdout: StdioCollector { id: list }
    onExited: code => {
      root.entries = list.text.split("\n").map(line => line.match(/^(\d+)\t(.*)$/)).filter(m => m)
        .map(m => ({ id: m[1], label: m[2], isImage: m[2].includes("[[ binary data") }))
      // a failed list says nothing about which images are still in the history
      if (code === 0) pruner.running = true
    }
  }

  // Drops the images whose entry is gone and the oldest beyond 32 MB, and prints
  // the ids of the rest.
  Process {
    id: pruner
    command: ["sh", "-c", `mkdir -p "$1" && cd "$1" || exit
      shift; total=0
      ls -t | while read -r file; do
        case " $* " in *" \${file%.png} "*)
          total=$((total + $(stat -c %s "$file")))
          [ $total -le 33554432 ] && echo "\${file%.png}" && continue ;;
        esac
        rm -f -- "$file"
      done`, "sh", root.cacheDir, ...root.entries.filter(e => e.isImage).map(e => e.id)]
    stdout: StdioCollector { id: kept }
    onExited: {
      const images = {}
      for (const id of kept.text.split("\n")) if (id !== "") images[id] = `${root.cacheDir}/${id}.png`
      root.images = images
      Qt.callLater(root.decodeNext)
    }
  }

  Process {
    id: decoder
    property string entryId: ""
    // renamed when complete, so a row never loads half an image
    command: root.pipe(entryId, `cliphist decode > "$2/$1.tmp" && [ -s "$2/$1.tmp" ] && mv "$2/$1.tmp" "$2/$1.png"`)
    onExited: code => {
      if (code === 0) root.images = Object.assign({}, root.images, { [entryId]: `${root.cacheDir}/${entryId}.png` })
      root.wanted.shift()
      Qt.callLater(root.decodeNext)
    }
  }
}
