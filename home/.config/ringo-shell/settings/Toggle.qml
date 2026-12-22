import QtQuick
import qs

// An on/off switch
Rectangle {
  id: root

  property bool checked: false
  signal toggled(bool checked)

  implicitWidth: 36
  implicitHeight: 20
  radius: height / 2
  color: checked ? Theme.accent : Theme.chipBgHover

  Rectangle {
    x: root.checked ? root.width - width - 3 : 3
    anchors.verticalCenter: parent.verticalCenter
    width: 14
    height: 14
    radius: 7
    color: root.checked ? Theme.walBg : Theme.fg
    Behavior on x { NumberAnimation { duration: Theme.motionBase; easing.type: Theme.easeOut } }
  }

  HoverHandler { cursorShape: Qt.PointingHandCursor }
  Press { onActivated: root.toggled(!root.checked) }
}
