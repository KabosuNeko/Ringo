import QtQuick
import QtQuick.Layouts
import Quickshell.Services.UPower

Item {
  id: root

  readonly property bool airplaneMode: !WifiController.enabled && !BluetoothController.enabled

  signal settingsRequested(string page)

  component Tile: Rectangle {
    id: tile
    property string icon
    property string title
    property string detail
    property bool on: false
    property string page: "" // its page in Settings: a right click, or the arrow
    signal clicked()

    Layout.fillWidth: true
    Layout.preferredHeight: 44
    radius: Theme.radiusLg
    color: on ? (tileHover.hovered ? Qt.lighter(Theme.accentSoft, 1.15) : Theme.accentSoft)
              : (tileHover.hovered ? Theme.chipBgHover : Theme.cardBg)
    border.width: 1
    border.color: on ? Theme.accent : Theme.cardBorder
    Behavior on color { ColorAnimation { duration: Theme.motionBase } }
    Behavior on border.color { ColorAnimation { duration: Theme.motionBase } }

    RowLayout {
      anchors.fill: parent
      anchors.margins: 8
      anchors.rightMargin: tile.page === "" ? 8 : 26 // the arrow
      spacing: 8

      Rectangle {
        Layout.preferredWidth: 28
        Layout.preferredHeight: 28
        radius: Theme.radiusMd
        color: tile.on ? Theme.accent : Theme.chipBg
        Behavior on color { ColorAnimation { duration: Theme.motionBase } }

        Text {
          anchors.centerIn: parent
          text: tile.icon
          color: tile.on ? Theme.bg : Theme.fg4
          font { family: Theme.nerdFontFamily; pixelSize: Theme.fontLg }
        }
      }

      ColumnLayout {
        Layout.fillWidth: true
        spacing: 1

        Text {
          text: tile.title
          color: Theme.fg
          font { family: Theme.fontFamily; pixelSize: Theme.fontSm; weight: 600; letterSpacing: 0.5 }
          elide: Text.ElideRight
          Layout.fillWidth: true
        }

        Text {
          text: tile.detail
          textFormat: Text.PlainText
          color: tile.on ? Theme.fg : Theme.fg5
          font { family: Theme.fontFamily; pixelSize: Theme.fontXs; weight: 400 }
          elide: Text.ElideRight
          Layout.fillWidth: true
        }
      }
    }

    HoverHandler { id: tileHover }
    MouseArea {
      anchors.fill: parent
      acceptedButtons: tile.page === "" ? Qt.LeftButton : Qt.LeftButton | Qt.RightButton
      cursorShape: Qt.PointingHandCursor
      onClicked: mouse => mouse.button === Qt.RightButton ? root.settingsRequested(tile.page) : tile.clicked()
    }

    Text {
      visible: tile.page !== ""
      anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
      text: "\uf054"
      color: linkHover.hovered ? Theme.accent : Theme.fg5
      font { family: Theme.nerdFontFamily; pixelSize: Theme.fontXs }
      HoverHandler { id: linkHover }
      MouseArea {
        anchors.fill: parent
        anchors.margins: -8
        cursorShape: Qt.PointingHandCursor
        Accessible.role: Accessible.Button
        Accessible.name: "Open in Settings"
        onClicked: root.settingsRequested(tile.page)
      }
    }
  }

  // the radios airplane mode found on: only those come back
  property var grounded: null
  onAirplaneModeChanged: if (!airplaneMode) grounded = null
  function setAirplaneMode(on: bool): void {
    if (on && !airplaneMode && !grounded) grounded = { wifi: WifiController.enabled, bluetooth: BluetoothController.enabled }
    const back = grounded ?? { wifi: true, bluetooth: true }
    if (on || back.wifi) WifiController.setEnabled(!on)
    if (on || back.bluetooth) BluetoothController.setEnabled(!on)
  }

  implicitHeight: bentoGrid.implicitHeight

  GridLayout {
    id: bentoGrid
    anchors.fill: parent
    columns: 2
    rowSpacing: 6
    columnSpacing: 6

    Tile {
      icon: "\uf1eb"
      title: "Wi-fi"
      page: "network"
      on: WifiController.enabled
      detail: !WifiController.enabled ? "Disabled"
            : WifiController.currentSsid || WifiController.statusText
      onClicked: WifiController.setEnabled(!WifiController.enabled)
    }

    Tile {
      icon: "\uf294"
      title: "Bluetooth"
      page: "bluetooth"
      on: BluetoothController.enabled
      detail: !BluetoothController.enabled ? "Disabled"
            : BluetoothController.currentDeviceName || BluetoothController.statusText || "Disconnected"
      onClicked: BluetoothController.setEnabled(!BluetoothController.enabled)
    }

    Tile {
      readonly property var profile: PowerProfiles.profile
      icon: String.fromCodePoint(profile === PowerProfile.Performance ? 0xf135 : profile === PowerProfile.PowerSaver ? 0xf032a : 0xf029a)
      title: "Performance"
      on: profile !== PowerProfile.Balanced
      detail: profile === PowerProfile.PowerSaver ? "Power-saver" : profile === PowerProfile.Performance ? "Performance" : "Balanced"
      onClicked: {
        const order = [PowerProfile.PowerSaver, PowerProfile.Balanced]
        if (PowerProfiles.hasPerformanceProfile) order.push(PowerProfile.Performance)
        PowerProfiles.profile = order[(order.indexOf(profile) + 1) % order.length]
      }
    }

    Tile {
      icon: "\uf1f6"
      title: "Quiet mode"
      on: Notifier.quiet
      detail: Notifier.quiet ? Notifier.quietReason : "Off"
      onClicked: Notifier.dndEnabled = !Notifier.dndEnabled
    }

    Tile {
      icon: "\uf0f4"
      title: "Keep awake"
      on: KeepAwake.on
      detail: KeepAwake.on ? "No dim, lock or sleep" : "Off"
      onClicked: KeepAwake.on = !KeepAwake.on
    }

    Tile {
      icon: on ? "\uf186" : "\uf185"
      title: "Night light"
      on: NightLightController.active
      detail: !NightLightController.enabled ? "Disabled"
            : NightLightController.active ? NightLightController.temperature + "K"
            : NightLightController.error.length > 0 ? "Unavailable" : "Starting"
      onClicked: NightLightController.enabled = !NightLightController.enabled
    }
  }
}
