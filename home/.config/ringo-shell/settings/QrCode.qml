import QtQuick
import QtQuick.Layouts
import Quickshell.Io
import qs

// `text` as a QR code, dark on light whatever the theme: that scans best
RowLayout {
  id: root
  property string text
  property string hint
  property string png: ""
  spacing: 12

  onTextChanged: {
    png = ""
    // on stdin: arguments show in the process list, and the text may hold a password
    if (text !== "") encoder.running = true
  }
  Process {
    id: encoder
    command: ["sh", "-c", "qrencode -o - -s 6 -m 2 | base64 -w0"]
    stdinEnabled: true
    onStarted: { write(root.text); stdinEnabled = false }
    onExited: stdinEnabled = true
    stdout: StdioCollector { onStreamFinished: root.png = text.trim() }
  }
  Rectangle {
    implicitWidth: 180
    implicitHeight: 180
    color: "white"
    radius: Theme.radiusMd
    Image {
      anchors { fill: parent; margins: 6 }
      source: root.png === "" ? "" : "data:image/png;base64," + root.png
      fillMode: Image.PreserveAspectFit
      smooth: false
    }
  }
  T { Layout.fillWidth: true; text: root.png === "" && !encoder.running ? "No QR code: qrencode is missing" : root.hint; color: Theme.fg4; size: -1; wrapMode: Text.Wrap; elide: Text.ElideNone }
}
