import QtQuick
import QtQuick.Layouts

// A slider over [from, to] in steps, with its value printed beside it
RowLayout {
  id: root

  property real value
  property real from: 0
  property real to: 1
  property real step: 1
  property int decimals: 0
  property string suffix: ""
  signal moved(real value)

  implicitWidth: 220
  // Setting stretches it to its share of the row
  readonly property bool stretches: true
  spacing: 8

  Slider {
    Layout.fillWidth: true
    value: root.value - root.from
    max: root.to - root.from
    keyStep: root.step
    onMoved: v => {
      const snapped = Math.round((v + root.from) / root.step) * root.step
      const out = Number(Math.max(root.from, Math.min(root.to, snapped)).toFixed(root.decimals))
      if (out !== root.value) root.moved(out)
    }
  }
  T {
    Layout.preferredWidth: 52
    horizontalAlignment: Text.AlignRight
    text: root.value.toFixed(root.decimals) + root.suffix
  }
}
