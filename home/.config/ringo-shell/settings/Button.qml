import QtQuick
import qs

// A text button; `accent` for the main action
Rectangle {
  id: root

  property string text
  property bool accent: false
  signal clicked()

  implicitWidth: label.implicitWidth + 24
  implicitHeight: 26
  radius: Theme.radiusMd
  opacity: enabled ? 1 : 0.5
  color: accent ? Theme.accent : hover.hovered ? Theme.chipBgHover : Theme.chipBg

  T { id: label; anchors.centerIn: parent; text: root.text; color: root.accent ? Theme.walBg : Theme.fg }
  HoverHandler { id: hover; cursorShape: root.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor }
  Press { onActivated: root.clicked() }
}
