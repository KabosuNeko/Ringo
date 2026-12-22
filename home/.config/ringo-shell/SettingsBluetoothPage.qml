import QtQuick
import QtQuick.Layouts
import Quickshell

// SettingsPanel sub-surface; reads panel state through `panel`, its creation context.
ColumnLayout {
  id: btPage
  property alias repeater: btRepeater
  property alias list: btList
  anchors.fill: parent
  spacing: 2
  visible: panel.page === "bluetooth"

  Rectangle {
    id: btHeader

    Layout.fillWidth: true
    Layout.preferredHeight: 32
    radius: Theme.radiusLg
    color: panel.selectedIndex === 1 || btHeaderHover.hovered ? Theme.bg5 : "transparent"
    border.width: panel.selectedIndex === 1 ? 1 : 0
    border.color: Theme.accent

    Behavior on color { ColorAnimation { duration: Theme.motionFast } }

    HoverHandler { id: btHeaderHover }

    MouseArea {
      anchors.fill: parent
      cursorShape: Qt.PointingHandCursor
      onClicked: {
        panel.selectRow(1)
        BluetoothController.setEnabled(!BluetoothController.enabled)
      }
    }

    RowLayout {
      anchors.fill: parent
      anchors.leftMargin: 10
      anchors.rightMargin: 10
      spacing: 8

      Text {
        text: "\uf294"
        color: panel.selectedIndex === 1 ? Theme.accent : Theme.fg4
        font { family: Theme.nerdFontFamily; pixelSize: Theme.fontMd }
      }

      Text {
        Layout.fillWidth: true
        text: "Bluetooth"
        color: Theme.fg
        font { family: Theme.fontFamily; pixelSize: Theme.fontXs; weight: panel.selectedIndex === 1 ? 600 : 500 }
      }

      Text {
        text: BluetoothController.enabled
              ? (BluetoothController.currentDeviceName.length > 0 ? BluetoothController.currentDeviceName
                 : (BluetoothController.statusText.length > 0 ? BluetoothController.statusText : "Disconnected"))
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
          color: BluetoothController.enabled ? Theme.accent : Theme.chipBg

          Behavior on color { ColorAnimation { duration: Theme.motionFast } }

          Rectangle {
            width: 12
            height: 12
            y: 2
            x: BluetoothController.enabled ? 14 : 2
            radius: Theme.radiusSm
            color: BluetoothController.enabled ? Theme.bg : Theme.fg4

            Behavior on x { NumberAnimation { duration: Theme.motionFast; easing.type: Theme.easeOut } }
            Behavior on color { ColorAnimation { duration: Theme.motionFast } }
          }
        }

        MouseArea {
          anchors.fill: parent
          cursorShape: Qt.PointingHandCursor
          onClicked: {
            panel.selectRow(1)
            BluetoothController.setEnabled(!BluetoothController.enabled)
          }
        }
      }
    }
  }

  Text {
    visible: BluetoothController.enabled && BluetoothController.adapterName.length > 0
    Layout.fillWidth: true
    Layout.leftMargin: 10
    text: "Visible as “" + BluetoothController.adapterName + "”"
    color: Theme.fg4
    font { family: Theme.fontFamily; pixelSize: Theme.fontXs }
    elide: Text.ElideRight
  }

  Text {
    visible: !BluetoothController.enabled
    Layout.fillWidth: true
    Layout.leftMargin: 10
    text: "Turn on Bluetooth to see devices"
    color: Theme.fg4
    font { family: Theme.fontFamily; pixelSize: Theme.fontXs }
    elide: Text.ElideRight
  }

  Rectangle {
    id: btScanRow

    // gated on the radio and on the work already in flight
    readonly property bool rowEnabled: BluetoothController.enabled && !BluetoothController.busy

    Layout.fillWidth: true
    Layout.preferredHeight: 32
    radius: Theme.radiusLg
    opacity: btScanRow.rowEnabled ? 1 : 0.45
    color: btScanRow.rowEnabled
           && (panel.selectedIndex === 2 || btScanHover.hovered) ? Theme.bg5 : "transparent"
    border.width: panel.selectedIndex === 2 ? 1 : 0
    border.color: Theme.accent

    Behavior on color { ColorAnimation { duration: Theme.motionFast } }

    HoverHandler { id: btScanHover }

    MouseArea {
      anchors.fill: parent
      cursorShape: btScanRow.rowEnabled ? Qt.PointingHandCursor : Qt.ArrowCursor
      enabled: btScanRow.rowEnabled
      onClicked: {
        panel.selectRow(2)
        BluetoothController.scan()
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
        visible: BluetoothController.scanning
        text: "Scanning…"
        color: Theme.fg4
        font { family: Theme.fontFamily; pixelSize: Theme.fontXs }
      }
    }
  }

  Text {
    visible: BluetoothController.enabled
    Layout.fillWidth: true
    Layout.leftMargin: 10
    text: "Right-click a paired device to forget it"
    color: Theme.fg5
    font { family: Theme.fontFamily; pixelSize: Theme.fontXs }
    elide: Text.ElideRight
  }

  Flickable {
    id: btList

    Layout.fillWidth: true
    Layout.fillHeight: true
    clip: true
    boundsBehavior: Flickable.StopAtBounds
    contentHeight: btColumn.implicitHeight
    contentWidth: width

    Column {
      id: btColumn
      width: btList.width
      spacing: 2

      Repeater {
        id: btRepeater
        model: ScriptModel { values: BluetoothController.devices }

        delegate: Rectangle {
          id: btDevRow
          required property var modelData
          required property int index
          readonly property bool connected: modelData.connected
          readonly property bool paired: modelData.paired

          readonly property int rowIndex: panel.listHeaderRows + index
          readonly property bool rowEnabled: BluetoothController.enabled && !BluetoothController.busy
          // what names this row across reorders
          readonly property string rowKey: modelData.address
          // selection follows the key, not the position: forgetting or a
          // device dropping out shifts the rows up under the cursor
          readonly property bool isSelected: panel.selectedKey.length > 0
                                             && panel.selectedKey === rowKey

          width: btColumn.width
          height: 32
          radius: Theme.radiusLg
          opacity: btDevRow.rowEnabled ? 1 : 0.45
          color: btDevRow.rowEnabled && (btDevRow.isSelected || btDevHover.hovered)
                 ? Theme.bg5 : "transparent"
          border.width: btDevRow.isSelected ? 1 : 0
          border.color: Theme.accent

          Behavior on color { ColorAnimation { duration: Theme.motionFast } }

          function activate(): void {
            if (!btDevRow.rowEnabled) return
            panel.selectRow(btDevRow.rowIndex)
            if (connected) { modelData.disconnect(); return }
            if (paired) { BluetoothController.connectTo(modelData); return }
            BluetoothController.pair(modelData)
          }

          HoverHandler { id: btDevHover }

          MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            cursorShape: btDevRow.rowEnabled ? Qt.PointingHandCursor : Qt.ArrowCursor
            enabled: btDevRow.rowEnabled
            onClicked: (mouse) => {
              if (mouse.button === Qt.RightButton) {
                panel.selectRow(btDevRow.rowIndex)
                if (paired) BluetoothController.forget(modelData)
                return
              }
              btDevRow.activate()
            }
          }

          RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 10
            anchors.rightMargin: 10
            spacing: 8

            Text {
              text: connected ? "\uf5b0" : paired ? "\uf0c1" : "\uf294"
              color: connected || btDevRow.isSelected ? Theme.accent : Theme.fg4
              font { family: Theme.nerdFontFamily; pixelSize: Theme.fontMd }
            }

            Text {
              Layout.fillWidth: true
              text: btDevRow.modelData.name
              color: Theme.fg
              font { family: Theme.fontFamily; pixelSize: Theme.fontXs; weight: connected ? 600 : 500 }
              elide: Text.ElideRight
            }

            Text {
              text: connected ? "Connected"
                    : paired ? ("Paired" + (btDevRow.modelData.batteryAvailable ? " • " + Math.round(btDevRow.modelData.battery * 100) + "%" : ""))
                    : "Not paired"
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
      visible: BluetoothController.enabled && btRepeater.count === 0
      x: 0
      y: btList.contentY
      width: btList.width
      height: btList.height
      horizontalAlignment: Text.AlignHCenter
      verticalAlignment: Text.AlignVCenter
      text: BluetoothController.scanning ? "Scanning…" : "No devices found"
      color: Theme.fg4
      font { family: Theme.fontFamily; pixelSize: Theme.fontXs }
    }
  }

  Text {
    visible: BluetoothController.errorMessage.length > 0
    Layout.fillWidth: true
    Layout.leftMargin: 10
    text: BluetoothController.errorMessage
    color: Theme.deleting
    font { family: Theme.fontFamily; pixelSize: Theme.fontXs }
    wrapMode: Text.WordWrap
  }
}
