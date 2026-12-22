import QtQuick
import qs

// A square button showing one glyph; `active` fills it with the accent
Rectangle {
  id: root

  property string icon
  property bool active: false
  property int size: 28
  signal clicked()

  implicitWidth: size
  implicitHeight: size
  radius: Theme.radiusMd
  color: active ? Theme.accent : hover.hovered ? Theme.chipBgHover : Theme.chipBg
  Behavior on color { ColorAnimation { duration: Theme.motionFast } }

  Text {
    anchors.centerIn: parent
    text: root.icon
    color: root.active ? Theme.walBg : Theme.fg
    font.family: Theme.nerdFontFamily
    font.pixelSize: Math.round(root.size * 0.5)
  }

  HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
  Press { onActivated: root.clicked() }
}
