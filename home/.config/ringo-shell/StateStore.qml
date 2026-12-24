pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Runtime state that survives a restart: the toggles the UI flips and the locked session.
Singleton {
  id: root

  readonly property string dir: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state")
                                + "/quickshell/ringo-shell"
  readonly property string path: dir + "/state.json"

  // Not a JsonAdapter: its keys are QML property names, and the saved ones
  // ("wallpaper.mode") have dots.
  readonly property var values: {
    try {
      const saved = JSON.parse(file.text())
      if (saved && typeof saved === "object" && !Array.isArray(saved)) return saved
    } catch (e) {}
    return {}
  }

  function get(key: string, fallback: var): var {
    return key in values ? values[key] : fallback
  }

  // undefined removes the key
  function set(key: string, value: var): void {
    if (values[key] === value) return
    values[key] = value
    file.setText(JSON.stringify(values, null, 4) + "\n")
  }

  FileView {
    id: file
    path: root.path
    blockLoading: true
    // a crash right after locking must still find the lock on disk
    blockWrites: true
    printErrors: false
    onSaveFailed: error => console.warn("state not saved:", root.path, FileViewError.toString(error))
  }
}
