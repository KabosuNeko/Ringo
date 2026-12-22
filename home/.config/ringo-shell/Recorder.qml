pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick

// recording state from the pid file record.sh keeps in XDG_RUNTIME_DIR
Singleton {
  id: root

  readonly property string pidFile: (Quickshell.env("XDG_RUNTIME_DIR") || "/tmp") + "/ringo_recording.pid"

  property bool active: false

  // pid file absent is the normal idle state, hence printErrors: false
  FileView {
    path: root.pidFile
    watchChanges: true
    printErrors: false
    onFileChanged: reload()
    onLoaded: root.active = true
    onLoadFailed: root.active = false
  }
}
