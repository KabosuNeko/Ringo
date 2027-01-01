pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "palette.js" as Palette

// Which wallpaper is shown and how: runs ringo-colors for the palette, then hands the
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
  readonly property bool busy: scan.running || hand.running

  property bool slideshowEnabled: StateStore.get("wallpaper.slideshow", false) === true
  // from the config, until IPC sets another one
  property int slideshowIntervalMinutes: Config.s.slideshowIntervalMinutes
  Connections {
    target: Config.s
    function onSlideshowIntervalMinutesChanged() { root.slideshowIntervalMinutes = Config.s.slideshowIntervalMinutes }
  }
  readonly property string slideshowDir: Config.s.wallpapersDir

  // the query only defeats the image cache: a reload shows a file edited in place
  property int revision: 0
  readonly property string shown: previewPath || path
  readonly property string source: shown === "" ? "" : fileUrl(shown) + "?v=" + revision

  // what the picker looks at: in this shell alone, nothing is saved and no app hears of it
  property string previewPath: ""
  property string previewScanned: ""
  // the path to apply next; of several that come in while wal runs only the last counts
  property var pending: null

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
    // pywal itself leaves "None" there for a fixed theme
    if (saved === "" || saved === "None") saved = StateStore.get("wallpaper.path", "")
    path = saved // on screen now; the palette follows, without a wallpaper too
    apply(saved)
  }

  readonly property string theme: Config.s.theme
  onThemeChanged: apply(path)
  Connections {
    target: Theme
    function onOwnAccentChanged() { root.apply(root.path) }
  }

  function apply(path: string): void {
    pending = path.startsWith("file://") ? decodeURIComponent(path.slice(7)) : expand(path)
    next()
  }

  function preview(path: string): void {
    previewPath = path
    if (path === "") {
      previewScanned = ""
      Theme.preview = null
    }
    next()
  }

  // a picture just chosen stays on screen until its colours have reached every app
  function endPreview(): void {
    if (previewPath !== (pending ?? (busy && scan.saves ? scan.target : ""))) preview("")
  }

  // One wal at a time; a choice goes before a preview. A fixed theme has the same colours for every picture.
  function next(): void {
    // not `busy`: that binding is still false when a second change comes in the same turn
    if (scan.running || hand.running) return
    if (pending !== null) {
      error = ""
      scan.saves = true
      scan.target = pending
      pending = null
    } else if (previewPath !== previewScanned && theme === "") {
      scan.saves = false
      scan.target = previewScanned = previewPath
    } else return
    scan.theme = theme
    // not a binding: one on root.theme still holds the old theme while onThemeChanged runs
    scan.exec([tool, "scan", scan.target, scan.theme])
  }

  function finish(): void {
    if (scan.saves && previewPath === scan.target) preview("")
    Qt.callLater(next)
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

  readonly property string tool: home + "/.local/bin/ringo-colors"

  // pywal's colours for the picture, lifted here, then handed to every app
  Process {
    id: scan
    property string target: ""
    property string theme: ""
    property bool saves: true
    stdout: StdioCollector { id: scanned }
    stderr: StdioCollector { id: scanError }
    onExited: code => {
      const said = scanError.text.trim().slice(-400)
      if (!saves) {
        if (root.previewPath === target) {
          // the picker itself says which picture cannot be read
          try { Theme.preview = Palette.scheme(scanned.text, target, false, Theme.ownAccent) } catch (e) { Theme.preview = null }
        }
        root.finish()
        return
      }
      if (code === 66) {
        root.error = said
        root.finish()
        return
      }
      root.path = target
      StateStore.set("wallpaper.path", target)
      try {
        if (code !== 0) throw new Error(said || "exit code " + code)
        const scheme = Palette.scheme(scanned.text, target, theme !== "", Theme.ownAccent)
        hand.exec([root.tool, "apply", JSON.stringify(scheme, null, 2)].concat(Palette.folderShades(scheme.special.accent)))
      } catch (e) {
        root.error = `no colours from ${theme || target}: ${e.message}`
        root.finish()
      }
    }
  }

  Process {
    id: hand
    stderr: StdioCollector { id: handError }
    onExited: code => {
      if (code !== 0) root.error = "colours not applied: " + (handError.text.trim().slice(-400) || "exit code " + code)
      Theme.reload() // the first colors.json of a new home has nobody watching it
      root.finish()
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
