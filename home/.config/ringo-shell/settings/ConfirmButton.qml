import QtQuick

// A Button for what cannot be undone: the first press asks, a second within 3 s confirms
Button {
  id: root
  property string label
  property bool asked: false
  signal confirmed()

  text: asked ? "Sure?" : label
  onClicked: {
    asked = !asked
    if (asked) calm.restart()
    else confirmed()
  }
  Timer { id: calm; interval: 3000; onTriggered: root.asked = false }
}
