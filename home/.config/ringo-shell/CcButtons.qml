import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower

Item {
  id: root

  readonly property real dpi: Config.dpiScale

  property bool controlCenterOpen: false
  readonly property bool airplaneMode: !WifiController.enabled && !BluetoothController.enabled

  signal settingsRequested(string page)

  // the way to the tile's page in Settings, for who does not know about the right click
  component PageLink: Text {
    signal clicked()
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
      onClicked: parent.clicked()
    }
  }

  function setAirplaneMode(on: bool): void {
    WifiController.setEnabled(!on)
    BluetoothController.setEnabled(!on)
  }

  function toggleAirplaneMode(): void {
    setAirplaneMode(!airplaneMode)
  }

  // UPower's charge limit: it keeps the setting across boots, and polkit lets the
  // active session change it without a password
  readonly property string batteryPath: {
    for (const d of UPower.devices.values)
      if (d.isLaptopBattery) return "/org/freedesktop/UPower/devices/battery_" + d.nativePath
    return ""
  }
  property bool chargeLimitSupported: false
  property bool chargeLimitOn: false
  property int chargeLimitEnd: 80
  // read once up front too, so the tile is in place before the first open
  onBatteryPathChanged: if (batteryPath) chargeLimitRead.running = true
  onControlCenterOpenChanged: if (controlCenterOpen && batteryPath) chargeLimitRead.running = true

  Process {
    id: chargeLimitRead
    command: ["busctl", "--system", "get-property", "org.freedesktop.UPower", root.batteryPath,
              "org.freedesktop.UPower.Device", "ChargeThresholdSupported", "ChargeThresholdEnabled",
              "ChargeEndThreshold"]
    stdout: StdioCollector {
      onStreamFinished: {
        const lines = text.trim().split("\n")
        root.chargeLimitSupported = lines[0] === "b true"
        root.chargeLimitOn = lines[1] === "b true"
        if (lines[2]) root.chargeLimitEnd = parseInt(lines[2].slice(2)) || 80
      }
    }
  }

  Process {
    id: chargeLimitSet
    onExited: (code) => {
      if (code !== 0) Notifier.post("Battery care", "UPower refused the change", "dialog-error", "Ringo")
      chargeLimitRead.running = true
    }
  }

  function toggleChargeLimit(): void {
    chargeLimitSet.command = ["busctl", "--system", "call", "org.freedesktop.UPower", root.batteryPath,
                              "org.freedesktop.UPower.Device", "EnableChargeThreshold", "b",
                              root.chargeLimitOn ? "false" : "true"]
    chargeLimitSet.running = true
  }

  implicitHeight: bentoGrid.implicitHeight

  GridLayout {
    id: bentoGrid
    anchors.fill: parent
    columns: 2
    rowSpacing: 6
    columnSpacing: 6

    Rectangle {
      id: wifiBtn
      Layout.fillWidth: true
      Layout.preferredHeight: 44
      radius: Theme.radiusLg
      color: WifiController.enabled
              ? (wifiHover.hovered ? Qt.lighter(Theme.accentSoft, 1.15) : Theme.accentSoft)
              : (wifiHover.hovered ? Theme.chipBgHover : Theme.cardBg)
      border.width: 1
      border.color: WifiController.enabled ? Theme.accent : Theme.cardBorder
      Behavior on color { ColorAnimation { duration: Theme.motionBase } }
      Behavior on border.color { ColorAnimation { duration: Theme.motionBase } }

      RowLayout {
        anchors.fill: parent
        anchors.margins: 8
        anchors.rightMargin: 26 // the PageLink
        spacing: 8

        Rectangle {
          Layout.preferredWidth: 28
          Layout.preferredHeight: 28
          radius: Theme.radiusMd
          color: WifiController.enabled ? Theme.accent : Theme.chipBg
          Behavior on color { ColorAnimation { duration: Theme.motionBase } }

          Text {
            anchors.centerIn: parent
            text: "\uf1eb"
            color: WifiController.enabled ? Theme.bg : Theme.fg4
            font { family: Theme.nerdFontFamily; pixelSize: Theme.fontLg }
          }
        }

        ColumnLayout {
          Layout.fillWidth: true
          spacing: 1

          Text {
            text: "Wi-fi"
            color: Theme.fg
            font { family: Theme.fontFamily; pixelSize: Theme.fontSm; weight: 600 }
            font.letterSpacing: 0.5
            elide: Text.ElideRight
            Layout.fillWidth: true
          }

          Text {
            text: !WifiController.enabled ? "Disabled"
                : WifiController.currentSsid.length > 0 ? WifiController.currentSsid
                : (WifiController.statusText.length > 0 ? WifiController.statusText : "Disconnected")
            textFormat: Text.PlainText
            color: WifiController.enabled ? Theme.fg : Theme.fg5
            font { family: Theme.fontFamily; pixelSize: Theme.fontXs; weight: 400 }
            elide: Text.ElideRight
            Layout.fillWidth: true
          }
        }
      }

      HoverHandler { id: wifiHover }
      MouseArea {
        id: wifiMouse
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        cursorShape: Qt.PointingHandCursor
        // Right-click now opens the Wi-fi page inside the Settings menu.
        onClicked: (mouse) => {
          if (mouse.button === Qt.RightButton) {
            root.settingsRequested("network")
            return
          }
          WifiController.setEnabled(!WifiController.enabled)
        }
      }

      PageLink {
        onClicked: root.settingsRequested("network")
        anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
      }
    }

    Rectangle {
      id: btBtn
      Layout.fillWidth: true
      Layout.preferredHeight: 44
      radius: Theme.radiusLg
      color: BluetoothController.enabled
              ? (btHover.hovered ? Qt.lighter(Theme.accentSoft, 1.15) : Theme.accentSoft)
              : (btHover.hovered ? Theme.chipBgHover : Theme.cardBg)
      border.width: 1
      border.color: BluetoothController.enabled ? Theme.accent : Theme.cardBorder
      Behavior on color { ColorAnimation { duration: Theme.motionBase } }
      Behavior on border.color { ColorAnimation { duration: Theme.motionBase } }

      RowLayout {
        anchors.fill: parent
        anchors.margins: 8
        anchors.rightMargin: 26 // the PageLink
        spacing: 8

        Rectangle {
          Layout.preferredWidth: 28
          Layout.preferredHeight: 28
          radius: Theme.radiusMd
          color: BluetoothController.enabled ? Theme.accent : Theme.chipBg
          Behavior on color { ColorAnimation { duration: Theme.motionBase } }

          Text {
            anchors.centerIn: parent
            text: "\uf294"
            color: BluetoothController.enabled ? Theme.bg : Theme.fg4
            font { family: Theme.nerdFontFamily; pixelSize: Theme.fontLg }
          }
        }

        ColumnLayout {
          Layout.fillWidth: true
          spacing: 1

          Text {
            text: "Bluetooth"
            color: Theme.fg
            font { family: Theme.fontFamily; pixelSize: Theme.fontSm; weight: 600 }
            font.letterSpacing: 0.5
            elide: Text.ElideRight
            Layout.fillWidth: true
          }

          Text {
            text: !BluetoothController.enabled ? "Disabled"
                : BluetoothController.currentDeviceName.length > 0 ? BluetoothController.currentDeviceName
                : (BluetoothController.statusText.length > 0 ? BluetoothController.statusText : "Disconnected")
            textFormat: Text.PlainText
            color: BluetoothController.enabled ? Theme.fg : Theme.fg5
            font { family: Theme.fontFamily; pixelSize: Theme.fontXs; weight: 400 }
            elide: Text.ElideRight
            Layout.fillWidth: true
          }
        }
      }

      HoverHandler { id: btHover }
      MouseArea {
        id: btMouse
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        cursorShape: Qt.PointingHandCursor
        // Right-click now opens the Bluetooth page inside the Settings menu.
        onClicked: (mouse) => {
          if (mouse.button === Qt.RightButton) {
            root.settingsRequested("bluetooth")
            return
          }
          BluetoothController.setEnabled(!BluetoothController.enabled)
        }
      }

      PageLink {
        onClicked: root.settingsRequested("bluetooth")
        anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
      }
    }

    Rectangle {
      id: ppBtn
      Layout.fillWidth: true
      Layout.preferredHeight: 44
      radius: Theme.radiusLg
      readonly property string currentProfile: PowerProfiles.profile === PowerProfile.PowerSaver ? "power-saver"
                                             : PowerProfiles.profile === PowerProfile.Performance ? "performance"
                                             : "balanced"

      function cycleProfile(): void {
        const order = [PowerProfile.PowerSaver, PowerProfile.Balanced]
        if (PowerProfiles.hasPerformanceProfile) order.push(PowerProfile.Performance)
        PowerProfiles.profile = order[(order.indexOf(PowerProfiles.profile) + 1) % order.length]
      }
      readonly property bool isCustomProfile: currentProfile !== "balanced"

      color: isCustomProfile
             ? (ppHover.hovered ? Qt.lighter(Theme.accentSoft, 1.15) : Theme.accentSoft)
             : (ppHover.hovered ? Theme.chipBgHover : Theme.cardBg)
      border.width: 1
      border.color: isCustomProfile ? Theme.accent : Theme.cardBorder
      Behavior on color { ColorAnimation { duration: Theme.motionBase } }
      Behavior on border.color { ColorAnimation { duration: Theme.motionBase } }

      RowLayout {
        anchors.fill: parent
        anchors.margins: 8
        spacing: 8

        Rectangle {
          Layout.preferredWidth: 28
          Layout.preferredHeight: 28
          radius: Theme.radiusMd
          color: ppBtn.isCustomProfile ? Theme.accent : Theme.chipBg
          Behavior on color { ColorAnimation { duration: Theme.motionBase } }

          Text {
            anchors.centerIn: parent
            text: ppBtn.currentProfile === "performance" ? String.fromCodePoint(0xf135)
                : ppBtn.currentProfile === "power-saver" ? String.fromCodePoint(0xf032a)
                : String.fromCodePoint(0xf029a)
            color: ppBtn.isCustomProfile ? Theme.bg : Theme.fg4
            font { family: Theme.nerdFontFamily; pixelSize: Theme.fontLg }
          }
        }

        ColumnLayout {
          Layout.fillWidth: true
          spacing: 1

          Text {
            text: "Performance"
            color: Theme.fg
            font { family: Theme.fontFamily; pixelSize: Theme.fontSm; weight: 600 }
            font.letterSpacing: 0.5
            elide: Text.ElideRight
            Layout.fillWidth: true
          }

          Text {
            text: ppBtn.currentProfile.charAt(0).toUpperCase() + ppBtn.currentProfile.slice(1)
            color: ppBtn.isCustomProfile ? Theme.fg : Theme.fg5
            font { family: Theme.fontFamily; pixelSize: Theme.fontXs; weight: 400 }
            elide: Text.ElideRight
            Layout.fillWidth: true
          }
        }
      }

      HoverHandler { id: ppHover }
      MouseArea {
        id: ppMouse
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: ppBtn.cycleProfile()
      }
    }

    Rectangle {
      Layout.fillWidth: true
      Layout.preferredHeight: 44
      radius: Theme.radiusLg
      color: Notifier.quiet
              ? (dndHover.hovered ? Qt.lighter(Theme.accentSoft, 1.15) : Theme.accentSoft)
              : (dndHover.hovered ? Theme.chipBgHover : Theme.cardBg)
      border.width: 1
      border.color: Notifier.quiet ? Theme.accent : Theme.cardBorder
      Behavior on color { ColorAnimation { duration: Theme.motionBase } }
      Behavior on border.color { ColorAnimation { duration: Theme.motionBase } }

      RowLayout {
        anchors.fill: parent
        anchors.margins: 8
        spacing: 8

        Rectangle {
          Layout.preferredWidth: 28
          Layout.preferredHeight: 28
          radius: Theme.radiusMd
          color: Notifier.quiet ? Theme.accent : Theme.chipBg
          Behavior on color { ColorAnimation { duration: Theme.motionBase } }

          Text {
            anchors.centerIn: parent
            text: String.fromCodePoint(0xf1f6)
            color: Notifier.quiet ? Theme.bg : Theme.fg4
            font { family: Theme.nerdFontFamily; pixelSize: Theme.fontLg }
          }
        }

        ColumnLayout {
          Layout.fillWidth: true
          spacing: 1

          Text {
            text: "Quiet mode"
            color: Theme.fg
            font { family: Theme.fontFamily; pixelSize: Theme.fontSm; weight: 600 }
            font.letterSpacing: 0.5
            elide: Text.ElideRight
            Layout.fillWidth: true
          }

          Text {
            text: Notifier.quiet ? Notifier.quietReason : "Off"
            color: Notifier.quiet ? Theme.fg : Theme.fg5
            font { family: Theme.fontFamily; pixelSize: Theme.fontXs; weight: 400 }
            elide: Text.ElideRight
            Layout.fillWidth: true
          }
        }
      }

      HoverHandler { id: dndHover }
      MouseArea {
        id: dndMouse
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: Notifier.dndEnabled = !Notifier.dndEnabled
      }
    }

    Rectangle {
      Layout.fillWidth: true
      Layout.preferredHeight: 44
      radius: Theme.radiusLg
      color: KeepAwake.on
              ? (awakeHover.hovered ? Qt.lighter(Theme.accentSoft, 1.15) : Theme.accentSoft)
              : (awakeHover.hovered ? Theme.chipBgHover : Theme.cardBg)
      border.width: 1
      border.color: KeepAwake.on ? Theme.accent : Theme.cardBorder
      Behavior on color { ColorAnimation { duration: Theme.motionBase } }
      Behavior on border.color { ColorAnimation { duration: Theme.motionBase } }

      RowLayout {
        anchors.fill: parent
        anchors.margins: 8
        spacing: 8

        Rectangle {
          Layout.preferredWidth: 28
          Layout.preferredHeight: 28
          radius: Theme.radiusMd
          color: KeepAwake.on ? Theme.accent : Theme.chipBg
          Behavior on color { ColorAnimation { duration: Theme.motionBase } }

          Text {
            anchors.centerIn: parent
            text: String.fromCodePoint(0xf0f4)
            color: KeepAwake.on ? Theme.bg : Theme.fg4
            font { family: Theme.nerdFontFamily; pixelSize: Theme.fontLg }
          }
        }

        ColumnLayout {
          Layout.fillWidth: true
          spacing: 1

          Text {
            text: "Keep awake"
            color: Theme.fg
            font { family: Theme.fontFamily; pixelSize: Theme.fontSm; weight: 600 }
            font.letterSpacing: 0.5
            elide: Text.ElideRight
            Layout.fillWidth: true
          }

          Text {
            text: KeepAwake.on ? "No dim, lock or sleep" : "Off"
            color: KeepAwake.on ? Theme.fg : Theme.fg5
            font { family: Theme.fontFamily; pixelSize: Theme.fontXs; weight: 400 }
            elide: Text.ElideRight
            Layout.fillWidth: true
          }
        }
      }

      HoverHandler { id: awakeHover }
      MouseArea {
        id: awakeMouse
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: KeepAwake.on = !KeepAwake.on
      }
    }

    Rectangle {
      id: chargeLimitBtn
      visible: root.chargeLimitSupported
      Layout.fillWidth: true
      Layout.preferredHeight: 44
      radius: Theme.radiusLg
      color: root.chargeLimitOn
              ? (chargeLimitHover.hovered ? Qt.lighter(Theme.accentSoft, 1.15) : Theme.accentSoft)
              : (chargeLimitHover.hovered ? Theme.chipBgHover : Theme.cardBg)
      border.width: 1
      border.color: root.chargeLimitOn ? Theme.accent : Theme.cardBorder
      Behavior on color { ColorAnimation { duration: Theme.motionBase } }
      Behavior on border.color { ColorAnimation { duration: Theme.motionBase } }

      RowLayout {
        anchors.fill: parent
        anchors.margins: 8
        spacing: 8

        Rectangle {
          Layout.preferredWidth: 28
          Layout.preferredHeight: 28
          radius: Theme.radiusMd
          color: root.chargeLimitOn ? Theme.accent : Theme.chipBg
          Behavior on color { ColorAnimation { duration: Theme.motionBase } }

          Text {
            anchors.centerIn: parent
            text: String.fromCodePoint(0xf0083)
            color: root.chargeLimitOn ? Theme.bg : Theme.fg4
            font { family: Theme.nerdFontFamily; pixelSize: Theme.fontLg }
          }
        }

        ColumnLayout {
          Layout.fillWidth: true
          spacing: 1

          Text {
            text: "Battery care"
            color: Theme.fg
            font { family: Theme.fontFamily; pixelSize: Theme.fontSm; weight: 600 }
            font.letterSpacing: 0.5
            elide: Text.ElideRight
            Layout.fillWidth: true
          }

          Text {
            text: root.chargeLimitOn ? "Charges to " + root.chargeLimitEnd + "%" : "Off, charges to 100%"
            color: root.chargeLimitOn ? Theme.fg : Theme.fg5
            font { family: Theme.fontFamily; pixelSize: Theme.fontXs; weight: 400 }
            elide: Text.ElideRight
            Layout.fillWidth: true
          }
        }
      }

      HoverHandler { id: chargeLimitHover }
      MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        enabled: !chargeLimitSet.running
        onClicked: root.toggleChargeLimit()
      }
    }

    Rectangle {
      id: nightLightBtn
      Layout.fillWidth: true
      Layout.preferredHeight: 44
      radius: Theme.radiusLg
      color: NightLightController.active
              ? (nightLightHover.hovered ? Qt.lighter(Theme.accentSoft, 1.15) : Theme.accentSoft)
              : (nightLightHover.hovered ? Theme.chipBgHover : Theme.cardBg)
      border.width: 1
      border.color: NightLightController.active ? Theme.accent : Theme.cardBorder
      Behavior on color { ColorAnimation { duration: Theme.motionBase } }
      Behavior on border.color { ColorAnimation { duration: Theme.motionBase } }

      RowLayout {
        anchors.fill: parent
        anchors.margins: 8
        spacing: 8

        Rectangle {
          Layout.preferredWidth: 28
          Layout.preferredHeight: 28
          radius: Theme.radiusMd
          color: NightLightController.active ? Theme.accent : Theme.chipBg
          Behavior on color { ColorAnimation { duration: Theme.motionBase } }

          Text {
            anchors.centerIn: parent
            text: NightLightController.active ? "\uf186" : "\uf185"
            color: NightLightController.active ? Theme.bg : Theme.fg4
            font { family: Theme.nerdFontFamily; pixelSize: Theme.fontLg }
          }
        }

        ColumnLayout {
          Layout.fillWidth: true
          spacing: 1

          Text {
            text: "Night light"
            color: Theme.fg
            font { family: Theme.fontFamily; pixelSize: Theme.fontSm; weight: 600 }
            font.letterSpacing: 0.5
            elide: Text.ElideRight
            Layout.fillWidth: true
          }

          Text {
            text: !NightLightController.enabled ? "Disabled"
                : NightLightController.active ? NightLightController.temperature + "K"
                : NightLightController.error.length > 0 ? "Unavailable" : "Starting"
            color: NightLightController.active ? Theme.fg : Theme.fg5
            font { family: Theme.fontFamily; pixelSize: Theme.fontXs; weight: 400 }
            elide: Text.ElideRight
            Layout.fillWidth: true
          }
        }
      }

      HoverHandler { id: nightLightHover }
      MouseArea {
        id: nightLightMouse
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: NightLightController.enabled = !NightLightController.enabled
      }
    }
  }
}
