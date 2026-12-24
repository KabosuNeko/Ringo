pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "niri.js" as Niri

// Writes what Settings changed about niri to a file its config includes last; niri reloads it by itself.
Singleton {
  id: root

  // fixed: niri's include names it
  readonly property string path: Quickshell.env("HOME") + "/.local/state/quickshell/ringo-shell/niri.kdl"
  property var outputs: StateStore.get("niri.outputs", {})
  property var appOpacity: StateStore.get("niri.appOpacity", {})
  property string error: ""

  function setOutputs(value: var): void { outputs = value; StateStore.set("niri.outputs", value) }
  function setAppOpacity(app: string, percent: int): void {
    const next = Object.assign({}, appOpacity)
    if (percent >= 100) delete next[app]
    else next[app] = percent
    appOpacity = next
    StateStore.set("niri.appOpacity", next)
  }

  // The launcher's tool. It has the keyboard then, so the window meant is the last focused one; it is gone before niri answers.
  function setFocusedOpacity(percent: int): void { focused.percent = percent; focused.running = true }
  Process {
    id: focused
    property int percent: 100
    command: ["niri", "msg", "--json", "windows"]
    stdout: StdioCollector {
      onStreamFinished: {
        const at = w => (w.focus_timestamp?.secs ?? 0) + (w.focus_timestamp?.nanos ?? 0) / 1e9
        const app = (text.trim() ? JSON.parse(text) : []).sort((a, b) => at(b) - at(a))[0]?.app_id
        if (app) root.setAppOpacity(app, focused.percent)
      }
    }
  }

  readonly property string text: Niri.config(Config.s, Config.saved,
    { outputs: outputs, appOpacity: appOpacity, accent: String(Theme.accent).slice(0, 7) })
  onTextChanged: settle.restart()

  Timer { id: settle; interval: 500; running: true; onTriggered: if (!writer.running) writer.write() }
  Process {
    id: writer
    property string written: ""
    function write(): void { written = root.text; running = true }
    // checked first: niri starts with its defaults when an included file is broken
    command: ["sh", "-c", `mkdir -p "\${1%/*}" && printf '%s' "$2" > "$1.new" || exit
      cmp -s "$1" "$1.new" && exec rm "$1.new"
      niri validate -c "$1.new" 2>&1 && mv "$1.new" "$1"`, "sh", root.path, written]
    stdout: StdioCollector { id: output }
    onExited: code => {
      root.error = code === 0 ? "" : output.text.trim().slice(-400) || "niri settings not saved"
      if (code !== 0) console.warn("niri settings:", root.error)
      if (written !== root.text) Qt.callLater(write)
    }
  }
}
