import QtQuick
import QtQuick.Layouts

// The volume of a Pipewire node, and whether it sounds
RowLayout {
  id: root
  required property var node
  property int max: 100
  readonly property bool stretches: true
  spacing: 8
  Range {
    Layout.fillWidth: true
    value: Math.round((root.node?.audio?.volume ?? 0) * 100)
    from: 0
    to: root.max
    suffix: "%"
    onMoved: v => root.node.audio.volume = v / 100
  }
  Toggle { checked: !(root.node?.audio?.muted ?? true); onToggled: on => root.node.audio.muted = !on }
}
