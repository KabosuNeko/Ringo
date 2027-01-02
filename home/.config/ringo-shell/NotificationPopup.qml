import QtQuick
import QtQuick.Layouts
import "markup.js" as Markup

// A notification as a card, or as one line that fits the bar
Item {
  id: root
  property bool active: false
  property bool compact: false
  property var notif: null
  readonly property real textScale: compact ? Config.s.pillScale : 1

  // the host owns the queue, so the popup only asks for the dismissal
  signal dismissRequested()

  implicitWidth: content.implicitWidth
  implicitHeight: content.implicitHeight
  opacity: active ? 1 : 0
  visible: opacity > 0
  Behavior on opacity { NumberAnimation { duration: Theme.motionBase } }

  onCompactChanged: reflow.restart()
  NumberAnimation { id: reflow; target: content; property: "opacity"; from: 0; to: 1; duration: Theme.motionSlow }

  RowLayout {
    id: content
    anchors.fill: parent
    spacing: root.compact ? 8 : 12

    Item {
      implicitWidth: root.compact ? 16 * Config.s.pillScale : 32
      implicitHeight: implicitWidth
      Layout.alignment: root.compact ? Qt.AlignVCenter : Qt.AlignTop

      Text {
        anchors.centerIn: parent
        text: String.fromCodePoint(0xf0f3)
        color: Theme.fg
        font { family: Theme.nerdFontFamily; pixelSize: root.compact ? Theme.fontMd * Config.s.pillScale : Theme.fontXxl }
        visible: notifIcon.status !== Image.Ready
      }

      Image {
        id: notifIcon
        anchors.fill: parent
        fillMode: Image.PreserveAspectCrop
        source: root.notif?.icon ?? ""
        sourceSize: Qt.size(64, 64)
        visible: status === Image.Ready
      }
    }

    GridLayout {
      columns: root.compact ? 2 : 1
      columnSpacing: 8
      rowSpacing: 3

      Text {
        text: root.notif?.summary ?? ""
        textFormat: Text.PlainText
        color: Theme.fg
        font { family: Theme.fontFamily; pixelSize: (root.compact ? Theme.fontSm : Theme.fontMd) * root.textScale; weight: 700 }
        elide: Text.ElideRight
        maximumLineCount: 1
        Layout.fillWidth: !root.compact || !body.visible
        // a long title leaves room for the text
        Layout.maximumWidth: root.compact && body.visible ? Config.s.notificationWidth * 0.45 : Number.POSITIVE_INFINITY
      }

      Text {
        id: body
        text: root.notif ? Markup.notificationBody(root.notif.body) : ""
        textFormat: Text.StyledText
        linkColor: Theme.accent
        color: Theme.fg4
        font { family: Theme.fontFamily; pixelSize: Theme.fontSm * root.textScale }
        elide: Text.ElideRight
        wrapMode: root.compact ? Text.NoWrap : Text.Wrap
        maximumLineCount: root.compact ? 1 : 2
        Layout.fillWidth: true
        visible: text !== ""
        onLinkActivated: (link) => {
          Qt.openUrlExternally(link)
          root.dismissRequested()
        }
      }

      NotificationActions {
        visible: !root.compact && actions.length > 0
        actions: root.notif?.actions ?? []
        onInvoked: root.dismissRequested()
      }
    }

    // buttons wait in the card
    Text {
      visible: root.compact && (root.notif?.actions.length ?? 0) > 0
      text: "\uf078"
      color: Theme.fg4
      font { family: Theme.nerdFontFamily; pixelSize: Theme.fontXs * root.textScale }
    }

    DismissButton {
      visible: !root.compact
      Layout.alignment: Qt.AlignTop
      onClicked: root.dismissRequested()
    }
  }
}
