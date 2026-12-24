import QtQuick
import qs

// A one-line text box; `accepted` fires on Enter or when focus leaves with a changed text (`enterOnly`: on Enter;
// leaving puts the saved text back)
Rectangle {
  id: root

  property string text
  property string placeholder
  property bool secret: false
  property bool enterOnly: false
  // what is typed now, before it is accepted
  readonly property alias value: input.text
  function clear() { input.text = "" }
  signal accepted(string text)

  implicitWidth: 220
  // Setting stretches it to its share of the row
  readonly property bool stretches: true
  implicitHeight: 26
  radius: Theme.radiusMd
  color: Theme.chipBg
  border.width: input.activeFocus ? 1 : 0
  border.color: Theme.accent

  TextInput {
    id: input
    anchors { fill: parent; leftMargin: 8; rightMargin: 8 }
    verticalAlignment: TextInput.AlignVCenter
    clip: true
    text: root.text
    echoMode: root.secret ? TextInput.Password : TextInput.Normal
    color: Theme.fg
    font.family: Theme.fontFamily
    font.pixelSize: Theme.fontMd
    // focus stays: dropping it would leave the keyboard nowhere (nav.js walks on from here)
    onAccepted: root.accepted(text)
    onActiveFocusChanged: {
      if (activeFocus || text === root.text) return
      if (root.enterOnly) text = Qt.binding(() => root.text)
      else root.accepted(text)
    }
    // Esc puts the saved text back; a second Esc goes on to the panel
    Keys.onEscapePressed: e => { e.accepted = text !== root.text; text = root.text }
  }
  T {
    anchors { left: parent.left; leftMargin: 8; verticalCenter: parent.verticalCenter }
    visible: input.text === "" && !input.activeFocus
    text: root.placeholder
    color: Theme.fg4
  }
}
