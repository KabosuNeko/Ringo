pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Which wallpaper is shown and how: runs wal for the palette, then hands the
// image to Wallpaper.qml, Backdrop.qml and LockScreen.qml.
Singleton {
  id: root

  readonly property var modes: ["fill", "fit", "spread", "stretch", "tile"]
  readonly property string home: Quickshell.env("HOME")
  readonly property string colorsPath: home + "/.cache/wal/colors.json"

  property string path: ""
  property string mode: {
    const saved = StateStore.get("wallpaper.mode", "fill")
    return modes.includes(saved) ? saved : "fill"
  }
  property string error: ""
  readonly property bool busy: pipeline.running

  property bool slideshowEnabled: StateStore.get("wallpaper.slideshow", false) === true
  property int slideshowIntervalMinutes: 30
  property string slideshowDir: ""

  // the query only defeats the image cache: a reload shows a file edited in place
  property int revision: 0
  readonly property string source: path === "" ? "" : fileUrl(path) + "?v=" + revision

  // apply() calls arriving while busy are coalesced
  property string pendingPath: ""

  onSlideshowEnabledChanged: StateStore.set("wallpaper.slideshow", slideshowEnabled)

  function expand(path: string): string {
    return path === "~" || path.startsWith("~/") ? home + path.slice(1) : path
  }

  // a '#' or '?' in a path would end it there, and Qt.resolvedUrl() leaves them as they are
  function fileUrl(path: string): string {
    return "file://" + expand(path).split("/").map(encodeURIComponent).join("/")
  }

  function setMode(mode: string): void {
    if (!modes.includes(mode)) {
      error = `invalid wallpaper mode: ${mode} (expected one of ${modes.join(", ")})`
      return
    }
    root.mode = mode
    StateStore.set("wallpaper.mode", mode)
  }

  // Restores the wallpaper wal last ran on.
  function start(): void {
    let saved = ""
    try { saved = JSON.parse(colors.text()).wallpaper || "" } catch (e) {}
    // a fixed theme leaves "None" there
    if (saved === "" || saved === "None") saved = StateStore.get("wallpaper.path", "")
    if (saved === "") {
      error = "no wallpaper recorded in " + colorsPath
      return
    }
    path = saved // on screen now; the palette follows
    apply(saved)
  }

  readonly property string theme: Config.s.theme
  onThemeChanged: if (path !== "") apply(path)

  function apply(path: string): void {
    if (busy) {
      pendingPath = path
      return
    }
    error = ""
    pipeline.target = path.startsWith("file://") ? decodeURIComponent(path.slice(7)) : expand(path)
    pipeline.running = true
  }

  function reload(): void {
    if (path === "") {
      error = "no wallpaper to reload"
      return
    }
    revision++
    apply(path)
  }

  function nextSlide(): void {
    if (!busy) lister.running = true
  }

  FileView {
    id: colors
    path: root.colorsPath
    blockLoading: true
    printErrors: false
  }

  Process {
    id: pipeline
    property string target: ""
    // TERM is ignored so a shell reload cannot kill wal between truncating
    // colors.json and writing it: start() reads the wallpaper back from there.
    // foot re-reads its colours on USR1.
    command: ["sh", "-c", `
      [ -f "$1" ] || { echo "wallpaper not found: $1"; exit 66; }
      trap '' TERM
      if [ "$2" ]; then wal --theme "$2" -q -n -e 2>&1; else wal -i "$1" -q -n -e 2>&1; fi || exit
      pkill -USR1 foot
      exit 0`, "sh", target, root.theme]
    stdout: StdioCollector { id: walOutput }
    onExited: code => {
      const output = walOutput.text.trim().slice(-400)
      if (code === 66) {
        root.error = output
      } else {
        if (code !== 0) root.error = `wal ${root.theme || target} failed (exit code ${code}): ${output || "(no output)"}`
        root.path = target
        StateStore.set("wallpaper.path", target)
      }
      if (root.pendingPath !== "") {
        const next = root.pendingPath
        root.pendingPath = ""
        Qt.callLater(root.apply, next)
      }
    }
  }

  Timer {
    interval: root.slideshowIntervalMinutes * 60000
    repeat: true
    running: root.slideshowEnabled && root.slideshowIntervalMinutes > 0 && root.slideshowDir !== ""
    onTriggered: root.nextSlide()
  }

  Process {
    id: lister
    // the trailing slash follows a symlinked folder
    command: ["find", root.expand(root.slideshowDir) + "/", "-xtype", "f",
              "(", "-iname", "*.png", "-o", "-iname", "*.jpg", "-o", "-iname", "*.jpeg",
              "-o", "-iname", "*.webp", "-o", "-iname", "*.bmp", ")", "-print0"]
    stdout: StdioCollector { id: listing }
    onExited: {
      const images = listing.text.split("\0").filter(p => p !== "")
        .map(p => p.replace(/\/+/g, "/")).filter(p => p !== root.path)
      if (images.length === 0) root.error = "no image to show from " + root.slideshowDir
      else root.apply(images[Math.floor(Math.random() * images.length)])
    }
  }
}
