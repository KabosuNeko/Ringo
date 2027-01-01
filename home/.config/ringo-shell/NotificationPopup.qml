import QtQuick
import QtQuick.Layouts
import "markup.js" as Markup

Item {
  id: root
  property bool active: false
  property var notif: null
  readonly property int textWidth: Config.s.notificationWidth - 100

  // the host owns the queue, so the popup only asks for the dismissal
  signal dismissRequested()

  anchors.centerIn: parent
  implicitWidth: content.implicitWidth
  implicitHeight: content.implicitHeight
  opacity: active ? 1 : 0
  visible: opacity > 0
  Behavior on opacity { NumberAnimation { duration: Theme.motionBase } }

  RowLayout {
    id: content
    anchors.fill: parent
    spacing: 10

    Text {
      text: String.fromCodePoint(0xf0f3)
      color: Theme.fg
      font { family: Theme.nerdFontFamily; pixelSize: Theme.fontXl }
      visible: notifIcon.status !== Image.Ready
    }

    Image {
      id: notifIcon
      Layout.preferredWidth: 23 * Config.s.dpiScale
      Layout.preferredHeight: 23 * Config.s.dpiScale
      fillMode: Image.PreserveAspectCrop
      source: root.notif?.icon ?? ""
      sourceSize: Qt.size(64, 64)
      visible: status === Image.Ready
    }

    ColumnLayout {
      spacing: 3
      Text {
        text: root.notif?.summary ?? ""
        textFormat: Text.PlainText
        color: Theme.fg
        font { family: Theme.fontFamily; pixelSize: Theme.fontXs; weight: 700 }
        elide: Text.ElideRight
        Layout.fillWidth: true
        Layout.maximumWidth: root.textWidth
      }

      Text {
        text: root.notif ? Markup.notificationBody(root.notif.body) : ""
        textFormat: Text.StyledText
        linkColor: Theme.accent
        color: Theme.fg4
        font { family: Theme.fontFamily; pixelSize: Theme.fontXs }
        elide: Text.ElideRight
        Layout.fillWidth: true
        Layout.maximumWidth: root.textWidth
        visible: text !== ""
        onLinkActivated: (link) => {
          Qt.openUrlExternally(link)
          root.dismissRequested()
        }
      }

      NotificationActions { actions: root.notif?.actions ?? []; onInvoked: root.dismissRequested() }
    }

    DismissButton { onClicked: root.dismissRequested() }
  }
}
