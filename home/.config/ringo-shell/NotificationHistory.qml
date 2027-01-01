pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "markup.js" as Markup

// The notifications kept, newest first, at the foot of the control center
Rectangle {
  id: root
  required property NotificationModule source
  property bool shown: false
  readonly property int count: source.notifications.length
  // the list has no height of its own until its first rows are made
  readonly property real listHeight: Math.min(list.contentHeight > 0 ? list.contentHeight : count * 48, 97)

  radius: Theme.radiusLg
  color: Theme.cardBg
  border.width: 1
  border.color: Theme.cardBorder
  clip: true
  visible: count > 0 && shown
  implicitHeight: visible ? titleBar.height + listHeight + 4 : 0

  Item {
    id: titleBar
    anchors { top: parent.top; left: parent.left; right: parent.right }
    height: 24

    Text {
      text: "Notifications (" + root.count + ")"
      color: Theme.fg
      font { family: Theme.fontFamily; pixelSize: Theme.fontXs; weight: 600; letterSpacing: 0.5 }
      anchors { left: parent.left; leftMargin: 12; verticalCenter: parent.verticalCenter }
    }

    Rectangle {
      width: 54
      height: 16
      radius: Theme.radiusMd
      color: clearAllHover.containsMouse ? Theme.focusBgL : Theme.bg1
      Behavior on color { ColorAnimation { duration: Theme.motionFast } }
      anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }

      Text {
        text: "Clear all"
        color: clearAllHover.containsMouse ? Theme.focusFg1 : Theme.fg3
        font { family: Theme.fontFamily; pixelSize: Theme.fontXs; weight: 400 }
        anchors.centerIn: parent
      }

      MouseArea {
        id: clearAllHover
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.source.clearAll()
      }
    }

    Rectangle {
      anchors { bottom: parent.bottom; left: parent.left; right: parent.right }
      height: 1
      color: Theme.cardBorder
    }
  }

  ListView {
    id: list
    anchors { top: titleBar.bottom; left: parent.left; right: parent.right; topMargin: 2; leftMargin: 4; rightMargin: 4 }
    height: root.listHeight
    spacing: 4
    // no rows while the control center is closed
    model: root.shown ? root.source.notificationsReversed : null
    clip: true
    interactive: contentHeight > height
    flickDeceleration: 3000
    maximumFlickVelocity: 2500
    boundsBehavior: Flickable.StopAtBounds
    cacheBuffer: 0

    ScrollBar.vertical: ScrollBar {
      id: scrollBar
      policy: ScrollBar.AlwaysOff
      visible: list.contentHeight > list.height
      width: 6
      anchors.rightMargin: 4
      z: 20
      contentItem: Rectangle {
        implicitWidth: 6
        radius: Theme.radiusXs
        color: scrollBar.pressed ? Theme.fg4
             : scrollHover.hovered ? Theme.fg5
             : Theme.borderBg2
        Behavior on color { ColorAnimation { duration: Theme.motionFast } }
        HoverHandler { id: scrollHover }
      }
    }

    delegate: Item {
      id: row
      required property var modelData
      required property int index
      function dismiss(): void { root.source.dismiss(modelData._id) }
      width: ListView.view.width
      height: content.implicitHeight + 7

      Text {
        text: "\uf0f3"
        color: Theme.fg
        font { family: Theme.nerdFontFamily; pixelSize: Theme.fontXl }
        visible: !icon.visible
        anchors { left: parent.left; top: parent.top; topMargin: 10; leftMargin: 12 }
      }

      Image {
        id: icon
        width: 22
        height: 22
        fillMode: Image.PreserveAspectFit
        asynchronous: true
        source: row.modelData.icon
        sourceSize: Qt.size(64, 64)
        visible: status === Image.Ready
        anchors { left: parent.left; top: parent.top; topMargin: 10; leftMargin: 12 }
      }

      ColumnLayout {
        id: content
        anchors { fill: parent; leftMargin: 44; rightMargin: 3; bottomMargin: 16 }
        spacing: 1

        Item {
          Layout.fillHeight: true
          Layout.topMargin: 8
          visible: !body.visible
        }

        RowLayout {
          Layout.fillWidth: true

          Text {
            text: row.modelData.summary
            textFormat: Text.PlainText
            color: Theme.fg
            font { family: Theme.fontFamily; pixelSize: Theme.fontSm; weight: 600 }
            elide: Text.ElideRight
            Layout.fillWidth: true
          }

          Text {
            text: Qt.formatTime(row.modelData.receivedTime, "hh:mm")
            color: Theme.fg5
            font { family: Theme.fontFamily; pixelSize: Theme.fontXs }
            Layout.bottomMargin: 5
          }

          DismissButton { onClicked: row.dismiss() }
        }

        Text {
          id: body
          text: Markup.notificationBody(row.modelData.body)
          textFormat: Text.StyledText
          linkColor: Theme.accent
          color: Theme.fg4
          font { family: Theme.fontFamily; pixelSize: Theme.fontXs; weight: 300 }
          wrapMode: Text.WordWrap
          Layout.fillWidth: true
          Layout.bottomMargin: 2
          visible: text !== ""
          onLinkActivated: link => {
            Qt.openUrlExternally(link)
            row.dismiss()
          }
        }

        NotificationActions { actions: row.modelData.actions; onInvoked: row.dismiss() }

        Item {
          Layout.fillHeight: true
          Layout.bottomMargin: 6
          visible: !body.visible
        }
      }

      Rectangle {
        anchors { bottom: parent.bottom; left: parent.left; right: parent.right; leftMargin: 8; rightMargin: 8 }
        height: 1
        color: Theme.cardBorder
        visible: row.index < root.count - 1
      }
    }
  }
}
