pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts

// The buttons an app put on its notification
RowLayout {
  id: root
  property var actions: []
  signal invoked()
  Layout.fillWidth: true
  Layout.topMargin: 2
  spacing: 4
  visible: actions.length > 0

  Repeater {
    model: root.actions

    Rectangle {
      required property var modelData
      implicitHeight: 20
      implicitWidth: label.implicitWidth + 12
      radius: Theme.radiusSm
      color: hover.containsMouse ? Theme.chipBgHover : Theme.chipBg
      border.width: 1
      border.color: Theme.chipBorder

      Text {
        id: label
        anchors.centerIn: parent
        text: parent.modelData.text
        textFormat: Text.PlainText
        color: Theme.fg
        font { family: Theme.fontFamily; pixelSize: Theme.fontXs; weight: 600 }
      }

      MouseArea {
        id: hover
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: {
          parent.modelData.invoke()
          root.invoked()
        }
      }
    }
  }
}
