import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Networking

// SettingsPanel sub-surface; reads panel state through `panel`, its creation context.
ColumnLayout {
  id: wifiPage
  property alias repeater: wifiRepeater
  property alias list: wifiList
  anchors.fill: parent
  spacing: 2
  visible: panel.page === "wifi"

  Rectangle {
    id: wifiHeader

    Layout.fillWidth: true
    Layout.preferredHeight: 32
    radius: Theme.radiusLg
    color: panel.selectedIndex === 1 || wifiHeaderHover.hovered ? Theme.bg5 : "transparent"
    border.width: panel.selectedIndex === 1 ? 1 : 0
    border.color: Theme.accent

    Behavior on color { ColorAnimation { duration: Theme.motionFast } }

    HoverHandler { id: wifiHeaderHover }

    MouseArea {
      anchors.fill: parent
      cursorShape: Qt.PointingHandCursor
      onClicked: {
        panel.selectRow(1)
        WifiController.setEnabled(!WifiController.enabled)
      }
    }

    RowLayout {
      anchors.fill: parent
      anchors.leftMargin: 10
      anchors.rightMargin: 10
      spacing: 8

      Text {
        text: "\uf1eb"
        color: panel.selectedIndex === 1 ? Theme.accent : Theme.fg4
        font { family: Theme.nerdFontFamily; pixelSize: Theme.fontMd }
      }

      Text {
        Layout.fillWidth: true
        text: "Wi-fi"
        color: Theme.fg
        font { family: Theme.fontFamily; pixelSize: Theme.fontXs; weight: panel.selectedIndex === 1 ? 600 : 500 }
      }

      Text {
        text: WifiController.enabled
              ? (WifiController.currentSsid.length > 0 ? WifiController.currentSsid
                 : (WifiController.statusText.length > 0 ? WifiController.statusText : "Disconnected"))
              : "Off"
        color: Theme.fg4
        font { family: Theme.fontFamily; pixelSize: Theme.fontXs }
        elide: Text.ElideRight
        Layout.maximumWidth: 140
      }

      Item {
        Layout.preferredWidth: 28
        Layout.preferredHeight: 16

        Rectangle {
          anchors.fill: parent
          radius: Theme.radiusMd
          color: WifiController.enabled ? Theme.accent : Theme.chipBg

          Behavior on color { ColorAnimation { duration: Theme.motionFast } }

          Rectangle {
            width: 12
            height: 12
            y: 2
            x: WifiController.enabled ? 14 : 2
            radius: Theme.radiusSm
            color: WifiController.enabled ? Theme.bg : Theme.fg4

            Behavior on x { NumberAnimation { duration: Theme.motionFast; easing.type: Theme.easeOut } }
            Behavior on color { ColorAnimation { duration: Theme.motionFast } }
          }
        }

        MouseArea {
          anchors.fill: parent
          cursorShape: Qt.PointingHandCursor
          onClicked: {
            panel.selectRow(1)
            WifiController.setEnabled(!WifiController.enabled)
          }
        }
      }
    }
  }

  Text {
    visible: !WifiController.enabled
    Layout.fillWidth: true
    Layout.leftMargin: 10
    Layout.preferredHeight: 16
    text: "Turn on Wi-fi to see networks"
    color: Theme.fg4
    font { family: Theme.fontFamily; pixelSize: Theme.fontXs }
    elide: Text.ElideRight
  }

  Rectangle {
    id: wifiScanRow

    // gated on the radio and on the work already in flight
    readonly property bool rowEnabled: WifiController.enabled && !WifiController.busy

    Layout.fillWidth: true
    Layout.preferredHeight: 32
    radius: Theme.radiusLg
    opacity: wifiScanRow.rowEnabled ? 1 : 0.45
    color: wifiScanRow.rowEnabled
           && (panel.selectedIndex === 2 || wifiScanHover.hovered) ? Theme.bg5 : "transparent"
    border.width: panel.selectedIndex === 2 ? 1 : 0
    border.color: Theme.accent

    Behavior on color { ColorAnimation { duration: Theme.motionFast } }

    HoverHandler { id: wifiScanHover }

    MouseArea {
      anchors.fill: parent
      cursorShape: wifiScanRow.rowEnabled ? Qt.PointingHandCursor : Qt.ArrowCursor
      enabled: wifiScanRow.rowEnabled
      onClicked: {
        panel.selectRow(2)
        WifiController.scan()
      }
    }

    RowLayout {
      anchors.fill: parent
      anchors.leftMargin: 10
      anchors.rightMargin: 10
      spacing: 8

      Text {
        text: "\uf021"
        color: panel.selectedIndex === 2 ? Theme.accent : Theme.fg4
        font { family: Theme.nerdFontFamily; pixelSize: Theme.fontMd }
      }

      Text {
        Layout.fillWidth: true
        text: "Scan"
        color: Theme.fg
        font { family: Theme.fontFamily; pixelSize: Theme.fontXs; weight: panel.selectedIndex === 2 ? 600 : 500 }
      }

      Text {
        visible: WifiController.scanning
        text: "Scanning…"
        color: Theme.fg4
        font { family: Theme.fontFamily; pixelSize: Theme.fontXs }
      }
    }
  }

  Text {
    visible: WifiController.enabled
    Layout.fillWidth: true
    Layout.leftMargin: 10
    text: "Right-click a saved network to forget it"
    color: Theme.fg5
    font { family: Theme.fontFamily; pixelSize: Theme.fontXs }
    elide: Text.ElideRight
  }

  Flickable {
    id: wifiList

    Layout.fillWidth: true
    Layout.fillHeight: true
    clip: true
    boundsBehavior: Flickable.StopAtBounds
    contentHeight: wifiColumn.implicitHeight
    contentWidth: width

    Column {
      id: wifiColumn
      width: wifiList.width
      spacing: 2

      Repeater {
        id: wifiRepeater
        // keeps the rows across a re-sort instead of rebuilding them
        model: ScriptModel { values: WifiController.networks }

        delegate: Rectangle {
          id: wifiNetRow
          required property var modelData
          required property int index
          readonly property bool connected: modelData.connected

          readonly property int rowIndex: panel.listHeaderRows + index
          readonly property bool rowEnabled: WifiController.enabled && !WifiController.busy
          // what names this row across reorders
          readonly property string rowKey: modelData.name
          // selection follows the key, not the position: a rescan re-sorts
          // the list and the highlight has to stay on the same network
          readonly property bool isSelected: panel.selectedKey.length > 0
                                             && panel.selectedKey === rowKey

          width: wifiColumn.width
          height: 32
          radius: Theme.radiusLg
          opacity: wifiNetRow.rowEnabled ? 1 : 0.45
          color: wifiNetRow.rowEnabled && (wifiNetRow.isSelected || wifiNetHover.hovered)
                 ? Theme.bg5 : "transparent"
          border.width: wifiNetRow.isSelected ? 1 : 0
          border.color: Theme.accent

          Behavior on color { ColorAnimation { duration: Theme.motionFast } }

          function activate(): void {
            if (!wifiNetRow.rowEnabled) return
            panel.selectRow(wifiNetRow.rowIndex)
            if (connected) { WifiController.disconnectCurrent(); return }
            // enterprise and WEP fail in the controller with a message, without a password prompt
            if (WifiController.needsPassword(modelData)) panel.startPassword(modelData.name)
            else WifiController.connectTo(modelData, "")
          }

          HoverHandler { id: wifiNetHover }

          MouseArea {
            anchors.fill: parent
            cursorShape: wifiNetRow.rowEnabled ? Qt.PointingHandCursor : Qt.ArrowCursor
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            enabled: wifiNetRow.rowEnabled
            onClicked: (mouse) => {
              if (mouse.button === Qt.RightButton) {
                panel.selectRow(wifiNetRow.rowIndex)
                if (modelData.known) WifiController.forget(modelData)
                return
              }
              wifiNetRow.activate()
            }
          }

          RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 10
            anchors.rightMargin: 10
            spacing: 8

            Text {
              text: modelData.security === WifiSecurityType.Open ? "\uf09c" : "\uf023"
              color: connected || wifiNetRow.isSelected ? Theme.accent : Theme.fg4
              font { family: Theme.nerdFontFamily; pixelSize: Theme.fontMd }
            }

            Text {
              Layout.fillWidth: true
              text: modelData.name
              color: Theme.fg
              font { family: Theme.fontFamily; pixelSize: Theme.fontXs; weight: connected ? 600 : 500 }
              elide: Text.ElideRight
            }

            Text {
              text: connected ? "Connected"
                    : modelData.known ? "Saved"
                    : Math.round(modelData.signalStrength * 100) + "%"
              color: connected ? Theme.accent : Theme.fg4
              font { family: Theme.fontFamily; pixelSize: Theme.fontXs }
            }
          }
        }
      }
    }

    // An empty list body must not read as broken. Pinned to the viewport
    // (contentItem scrolls with contentY), so it stays centred while empty.
    Text {
      visible: WifiController.enabled && wifiRepeater.count === 0
      x: 0
      y: wifiList.contentY
      width: wifiList.width
      height: wifiList.height
      horizontalAlignment: Text.AlignHCenter
      verticalAlignment: Text.AlignVCenter
      text: WifiController.scanning ? "Scanning…" : "No networks found"
      color: Theme.fg4
      font { family: Theme.fontFamily; pixelSize: Theme.fontXs }
    }
  }

  Text {
    visible: WifiController.errorMessage.length > 0
    Layout.fillWidth: true
    Layout.leftMargin: 10
    text: WifiController.errorMessage
    color: Theme.deleting
    font { family: Theme.fontFamily; pixelSize: Theme.fontXs }
    wrapMode: Text.WordWrap
  }
}
