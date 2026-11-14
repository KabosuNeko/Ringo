import QtQuick
import QtQuick.Layouts
import Quickshell.Io
import Quickshell.Services.Pipewire
import IslandBackend

// SettingsPanel sub-surface; reads panel state through `panel`, its creation context.
Rectangle {
  id: btPairOverlay
  property alias field: btSecretField

  visible: panel.page === "bluetooth" && BluetoothPairingAgent.requestActive
  anchors.fill: parent
  color: Theme.bg1
  radius: Theme.radiusPanel
  z: 10
  focus: true

  Keys.onReturnPressed: panel.submitPairing()
  Keys.onEnterPressed: panel.submitPairing()
  Keys.onEscapePressed: panel.cancelPairing()

  onVisibleChanged: {
    if (!visible) return
    btSecretField.text = ""
    panel.pairingError = ""
    if (BluetoothPairingAgent.requestRequiresInput) Qt.callLater(panel.focusBtSecret)
    else btPairOverlay.forceActiveFocus()
  }

  MouseArea { anchors.fill: parent }

  ColumnLayout {
    anchors.centerIn: parent
    width: parent.width - 32
    spacing: 10

    Text {
      Layout.fillWidth: true
      text: BluetoothPairingAgent.promptTitle.length > 0
            ? BluetoothPairingAgent.promptTitle
            : ("Pair with " + BluetoothPairingAgent.deviceName)
      color: Theme.fg
      font { family: Theme.fontFamily; pixelSize: Theme.fontLg; weight: 600 }
      wrapMode: Text.Wrap
    }

    Text {
      visible: BluetoothPairingAgent.promptMessage.length > 0
      Layout.fillWidth: true
      text: BluetoothPairingAgent.promptMessage
      color: Theme.fg4
      font { family: Theme.fontFamily; pixelSize: Theme.fontXs }
      wrapMode: Text.Wrap
    }

    // case 1: the agent wants a PIN or passkey typed in
    Rectangle {
      visible: BluetoothPairingAgent.requestRequiresInput
      Layout.fillWidth: true
      Layout.preferredHeight: 36
      radius: Theme.radiusMd
      color: Theme.bg4
      border.color: btSecretField.activeFocus ? Theme.accent : Theme.borderBg1
      border.width: btSecretField.activeFocus ? 2 : 1

      Behavior on border.color { ColorAnimation { duration: Theme.motionFast } }

      TextInput {
        id: btSecretField
        anchors.fill: parent
        leftPadding: 12
        rightPadding: 12
        color: Theme.fg
        font { family: Theme.fontFamily; pixelSize: Theme.fontMd }
        echoMode: TextInput.Normal
        verticalAlignment: TextInput.AlignVCenter
        selectByMouse: true
        selectionColor: Theme.accent
        selectedTextColor: Theme.bg
        clip: true
        inputMethodHints: BluetoothPairingAgent.requestNumericInput ? Qt.ImhDigitsOnly : Qt.ImhNone
        validator: BluetoothPairingAgent.requestNumericInput ? intValidator : null
        Keys.onReturnPressed: panel.submitPairing()
        Keys.onEscapePressed: panel.cancelPairing()

        IntValidator { id: intValidator; bottom: 0 }

        Text {
          anchors.left: parent.left
          anchors.leftMargin: 12
          anchors.verticalCenter: parent.verticalCenter
          text: BluetoothPairingAgent.requestNumericInput ? "Enter PIN or passkey..." : "Enter code..."
          color: Theme.fg4
          font: btSecretField.font
          visible: btSecretField.text.length === 0
        }
      }
    }

    // what the field is waiting for, when the submit was refused
    Text {
      visible: panel.pairingError.length > 0
      Layout.fillWidth: true
      text: panel.pairingError
      color: Theme.deleting
      font { family: Theme.fontFamily; pixelSize: Theme.fontXs }
      wrapMode: Text.Wrap
    }

    // case 2: display-only code / case 3: confirmation of a shown passkey
    Text {
      visible: !BluetoothPairingAgent.requestRequiresInput
               && BluetoothPairingAgent.displayedCode.length > 0
      Layout.fillWidth: true
      horizontalAlignment: Text.AlignHCenter
      text: BluetoothPairingAgent.displayedCode
      color: Theme.fg
      font { family: Theme.fontFamily; pixelSize: Theme.fontXxl; weight: 700 }
      font.letterSpacing: 3
    }

    RowLayout {
      spacing: 8

      Rectangle {
        visible: BluetoothPairingAgent.requestRequiresInput
                || BluetoothPairingAgent.requestRequiresConfirmation
        Layout.preferredWidth: 80
        Layout.preferredHeight: 30
        radius: Theme.radiusMd
        color: pairMA.containsMouse ? Qt.darker(Theme.accent, 1.15) : Theme.accent

        Text {
          anchors.centerIn: parent
          text: BluetoothPairingAgent.requestRequiresInput ? "Pair" : "Confirm"
          color: Theme.fg
          font { family: Theme.fontFamily; pixelSize: Theme.fontSm }
        }

        Behavior on color { ColorAnimation { duration: Theme.motionFast } }

        MouseArea {
          id: pairMA
          anchors.fill: parent
          hoverEnabled: true
          cursorShape: Qt.PointingHandCursor
          onClicked: panel.submitPairing()
        }
      }

      // passive display: acknowledging cancels the pending agent request
      Rectangle {
        visible: !BluetoothPairingAgent.requestRequiresInput
                 && !BluetoothPairingAgent.requestRequiresConfirmation
        Layout.preferredWidth: 80
        Layout.preferredHeight: 30
        radius: Theme.radiusMd
        color: pairOkMA.containsMouse ? Qt.darker(Theme.accent, 1.15) : Theme.accent

        Text {
          anchors.centerIn: parent
          text: "OK"
          color: Theme.fg
          font { family: Theme.fontFamily; pixelSize: Theme.fontSm }
        }

        Behavior on color { ColorAnimation { duration: Theme.motionFast } }

        MouseArea {
          id: pairOkMA
          anchors.fill: parent
          hoverEnabled: true
          cursorShape: Qt.PointingHandCursor
          onClicked: panel.submitPairing()
        }
      }

      Rectangle {
        visible: BluetoothPairingAgent.requestRequiresInput
                || BluetoothPairingAgent.requestRequiresConfirmation
        Layout.preferredWidth: 80
        Layout.preferredHeight: 30
        radius: Theme.radiusMd
        color: pairCancelMA.containsMouse ? Theme.focusBg1 : Theme.bg5

        Text {
          anchors.centerIn: parent
          text: BluetoothPairingAgent.requestRequiresConfirmation ? "Reject" : "Cancel"
          color: Theme.fg
          font { family: Theme.fontFamily; pixelSize: Theme.fontSm }
        }

        Behavior on color { ColorAnimation { duration: Theme.motionFast } }

        MouseArea {
          id: pairCancelMA
          anchors.fill: parent
          hoverEnabled: true
          cursorShape: Qt.PointingHandCursor
          onClicked: panel.cancelPairing()
        }
      }

      Item { Layout.fillWidth: true }
    }
  }
}
