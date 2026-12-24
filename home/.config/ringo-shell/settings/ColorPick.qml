import QtQuick
import qs

// A colour: a named choice (`choices`: [{ value, label }]), a palette swatch or a typed #rrggbb
Flow {
  id: root

  property string value
  property var choices: []
  signal picked(string value)

  spacing: 4

  Repeater {
    model: root.choices
    Button { required property var modelData; text: modelData.label; accent: root.value === modelData.value; onClicked: root.picked(modelData.value) }
  }
  Repeater {
    model: Theme.swatches
    Rectangle {
      required property string modelData
      width: 16
      height: 26
      radius: Theme.radiusMd
      color: modelData
      border.width: root.value.toLowerCase() === modelData.toLowerCase() ? 2 : 0
      border.color: Theme.fg
      HoverHandler { cursorShape: Qt.PointingHandCursor }
      Press { onActivated: root.picked(parent.modelData) }
    }
  }
  Field {
    implicitWidth: 90
    text: root.value.startsWith("#") ? root.value : ""
    placeholder: "#rrggbb"
    onAccepted: t => { if (/^#[0-9a-f]{6}$/i.test(t.trim())) root.picked(t.trim()) }
  }
}
