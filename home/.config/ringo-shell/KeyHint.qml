import QtQuick
import QtQuick.Layouts

// A key and what it does now, for the foot of a panel
RowLayout {
  id: hint
  property string key
  property string action
  spacing: 4

  Rectangle {
    radius: Theme.radiusXs
    color: Theme.chipBg
    border.width: 1
    border.color: Theme.cardBorder
    implicitWidth: 20
    implicitHeight: 14
    Text { anchors.centerIn: parent; text: hint.key; color: Theme.fg4; font { pixelSize: Theme.fontXs; weight: 600 } }
  }
  Text { text: hint.action; color: Theme.fg5; font { family: Theme.fontFamily; pixelSize: Theme.fontXs; weight: 500 } }
}
