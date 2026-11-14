import QtQuick
import QtQuick.Layouts
import Quickshell.Io
import Quickshell.Services.Pipewire
import IslandBackend

// SettingsPanel sub-surface; reads panel state through `panel`, its creation context.
Rectangle {
  id: passwordOverlay
  property alias field: passwordField

  visible: panel.passwordVisible
  anchors.fill: parent
  color: Theme.bg1
  radius: Theme.radiusPanel
  z: 10

  onVisibleChanged: {
    if (visible) {
      passwordField.text = ""
      Qt.callLater(panel.focusPassword)
    }
  }

  MouseArea { anchors.fill: parent }

  ColumnLayout {
    anchors.centerIn: parent
    width: parent.width - 32
    spacing: 10

    Text {
      Layout.fillWidth: true
      text: "Password for " + panel.passwordSsid
      color: Theme.fg
      font { family: Theme.fontFamily; pixelSize: Theme.fontLg; weight: 600 }
      wrapMode: Text.Wrap
    }

    // The attempt stays on screen until it is decided: a wrong password has to
    // be retypable right here, not from a one-line error at the page bottom.
    Text {
      visible: WifiController.busy && panel.pendingSsid.length > 0
      Layout.fillWidth: true
      text: "Connecting…"
      color: Theme.fg4
      font { family: Theme.fontFamily; pixelSize: Theme.fontXs }
    }

    Text {
      visible: !WifiController.busy && WifiController.errorMessage.length > 0
      Layout.fillWidth: true
      text: WifiController.errorMessage
      color: Theme.deleting
      font { family: Theme.fontFamily; pixelSize: Theme.fontXs }
      wrapMode: Text.Wrap
    }

    Rectangle {
      Layout.fillWidth: true
      Layout.preferredHeight: 36
      radius: Theme.radiusMd
      color: Theme.bg4
      border.color: passwordField.activeFocus ? Theme.accent : Theme.borderBg1
      border.width: passwordField.activeFocus ? 2 : 1

      Behavior on border.color { ColorAnimation { duration: Theme.motionFast } }

      TextInput {
        id: passwordField
        anchors.fill: parent
        enabled: !WifiController.busy
        leftPadding: 12
        rightPadding: 38
        color: Theme.fg
        font { family: Theme.fontFamily; pixelSize: Theme.fontMd }
        echoMode: panel.showPassword ? TextInput.Normal : TextInput.Password
        verticalAlignment: TextInput.AlignVCenter
        selectByMouse: true
        selectionColor: Theme.accent
        selectedTextColor: Theme.bg
        clip: true
        Keys.onReturnPressed: panel.submitPassword()
        Keys.onEscapePressed: panel.cancelPassword()

        Text {
          anchors.left: parent.left
          anchors.leftMargin: 12
          anchors.verticalCenter: parent.verticalCenter
          text: "Enter password..."
          color: Theme.fg4
          font: passwordField.font
          visible: passwordField.text.length === 0
        }
      }

      Rectangle {
        id: eyeBtn
        property bool showPassword: panel.showPassword

        anchors.right: parent.right
        anchors.rightMargin: 5
        anchors.verticalCenter: parent.verticalCenter
        width: 26
        height: 26
        radius: Theme.radiusSm
        color: eyeMA.containsMouse ? Theme.bg5 : "transparent"

        Text {
          anchors.centerIn: parent
          text: eyeBtn.showPassword ? "󰈈" : "󰈉"
          color: eyeBtn.showPassword ? Theme.accent : Theme.fg3
          font { family: Theme.nerdFontFamily; pixelSize: Theme.fontLg }
        }

        MouseArea {
          id: eyeMA
          Accessible.role: Accessible.Button
          Accessible.name: panel.showPassword ? "Hide password" : "Show password"
          anchors.fill: parent
          hoverEnabled: true
          cursorShape: Qt.PointingHandCursor
          onClicked: panel.showPassword = !panel.showPassword
        }
      }
    }

    RowLayout {
      spacing: 8

      Rectangle {
        Layout.preferredWidth: 80
        Layout.preferredHeight: 30
        radius: Theme.radiusMd
        opacity: joinMA.enabled ? 1 : 0.5
        color: joinMA.containsMouse ? Qt.darker(Theme.accent, 1.15) : Theme.accent

        Text {
          anchors.centerIn: parent
          text: "Join"
          color: Theme.fg
          font { family: Theme.fontFamily; pixelSize: Theme.fontSm }
        }

        Behavior on color { ColorAnimation { duration: Theme.motionFast } }

        MouseArea {
          id: joinMA
          anchors.fill: parent
          enabled: !WifiController.busy
          hoverEnabled: true
          cursorShape: joinMA.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
          onClicked: panel.submitPassword()
        }
      }

      Rectangle {
        Layout.preferredWidth: 80
        Layout.preferredHeight: 30
        radius: Theme.radiusMd
        color: cancelMA.containsMouse ? Theme.focusBg1 : Theme.bg5

        Text {
          anchors.centerIn: parent
          text: "Cancel"
          color: Theme.fg
          font { family: Theme.fontFamily; pixelSize: Theme.fontSm }
        }

        Behavior on color { ColorAnimation { duration: Theme.motionFast } }

        MouseArea {
          id: cancelMA
          anchors.fill: parent
          hoverEnabled: true
          cursorShape: Qt.PointingHandCursor
          onClicked: panel.cancelPassword()
        }
      }

      Item { Layout.fillWidth: true }
    }
  }
}
