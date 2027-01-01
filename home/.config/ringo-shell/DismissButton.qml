import QtQuick

Rectangle {
  id: root
  signal clicked()
  implicitWidth: 22
  implicitHeight: 22
  radius: height / 2
  color: hover.containsMouse ? Theme.focusBgL : "transparent"
  Behavior on color { ColorAnimation { duration: Theme.motionFast } }

  Text {
    anchors.centerIn: parent
    text: "\uf00d"
    color: hover.containsMouse ? Theme.focusFg1 : Theme.fg5
    font { family: Theme.nerdFontFamily; pixelSize: Theme.fontSm }
    Behavior on color { ColorAnimation { duration: Theme.motionBase } }
  }

  MouseArea {
    id: hover
    Accessible.role: Accessible.Button
    Accessible.name: "Dismiss notification"
    anchors.fill: parent
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    onClicked: root.clicked()
  }
}
