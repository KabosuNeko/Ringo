import QtQuick
import QtQuick.Layouts

// Polkit's password prompt (pkexec, systemctl, NetworkManager, ...) inside the
// island, styled like the Wi-Fi password prompt. shell.qml owns the agent and
// hosts this in its polkit slot.
Item {
  id: root

  property var flow: null
  // a submitted response is being checked; the next prompt or a failure ends it
  property bool waiting: false
  property bool showResponse: false

  implicitHeight: column.implicitHeight

  function submit(): void {
    if (!root.flow || root.waiting || !root.flow.isResponseRequired) return
    root.waiting = true
    root.flow.submit(field.text)
    field.text = ""
  }

  function cancel(): void {
    if (root.flow && !root.flow.isCompleted) root.flow.cancelAuthenticationRequest()
  }

  function focusField(): void { field.forceActiveFocus() }

  Connections {
    target: root.flow
    enabled: root.flow !== null
    function onIsResponseRequiredChanged(): void {
      if (!root.flow.isResponseRequired) return
      root.waiting = false
      field.forceActiveFocus()
    }
    function onAuthenticationFailed(): void { root.waiting = false }
  }

  ColumnLayout {
    id: column
    anchors { left: parent.left; right: parent.right; top: parent.top }
    spacing: 8

    RowLayout {
      spacing: 8

      Text {
        text: ""
        color: Theme.accent
        font { family: Theme.nerdFontFamily; pixelSize: Theme.fontLg }
      }

      Text {
        Layout.fillWidth: true
        text: "Authentication required"
        color: Theme.fg
        font { family: Theme.fontFamily; pixelSize: Theme.fontLg; weight: 600 }
        elide: Text.ElideRight
      }
    }

    Text {
      Layout.fillWidth: true
      text: root.flow ? root.flow.message : ""
      textFormat: Text.PlainText
      color: Theme.fg4
      wrapMode: Text.Wrap
      font { family: Theme.fontFamily; pixelSize: Theme.fontXs }
    }

    Rectangle {
      Layout.fillWidth: true
      Layout.preferredHeight: 36
      radius: Theme.radiusMd
      color: Theme.bg4
      border.color: field.activeFocus ? Theme.accent : Theme.borderBg1
      border.width: field.activeFocus ? 2 : 1
      Behavior on border.color { ColorAnimation { duration: Theme.motionFast } }

      TextInput {
        id: field
        anchors.fill: parent
        enabled: !root.waiting && root.flow !== null && root.flow.isResponseRequired
        leftPadding: 12
        rightPadding: 38
        color: Theme.fg
        font { family: Theme.fontFamily; pixelSize: Theme.fontMd }
        echoMode: root.showResponse || (root.flow && root.flow.responseVisible)
                  ? TextInput.Normal : TextInput.Password
        verticalAlignment: TextInput.AlignVCenter
        selectByMouse: true
        selectionColor: Theme.accent
        selectedTextColor: Theme.bg
        clip: true
        Keys.onReturnPressed: root.submit()
        Keys.onEnterPressed: root.submit()
        Keys.onEscapePressed: root.cancel()

        Text {
          anchors.left: parent.left
          anchors.leftMargin: 12
          anchors.verticalCenter: parent.verticalCenter
          visible: field.text.length === 0
          text: root.waiting ? "Checking…"
              : ((root.flow ? root.flow.inputPrompt : "") || "Password").replace(/[\s:]+$/, "") + "..."
          color: Theme.fg4
          font: field.font
        }
      }

      Rectangle {
        visible: !(root.flow && root.flow.responseVisible)
        anchors.right: parent.right
        anchors.rightMargin: 5
        anchors.verticalCenter: parent.verticalCenter
        width: 26
        height: 26
        radius: Theme.radiusSm
        color: eyeArea.containsMouse ? Theme.bg5 : "transparent"

        Text {
          anchors.centerIn: parent
          text: root.showResponse ? "󰈈" : "󰈉"
          color: root.showResponse ? Theme.accent : Theme.fg3
          font { family: Theme.nerdFontFamily; pixelSize: Theme.fontLg }
        }

        MouseArea {
          id: eyeArea
          anchors.fill: parent
          hoverEnabled: true
          cursorShape: Qt.PointingHandCursor
          Accessible.role: Accessible.Button
          Accessible.name: root.showResponse ? "Hide password" : "Show password"
          onClicked: root.showResponse = !root.showResponse
        }
      }
    }

    Text {
      Layout.fillWidth: true
      visible: text.length > 0
      text: root.flow ? root.flow.supplementaryMessage : ""
      textFormat: Text.PlainText
      color: root.flow && root.flow.supplementaryIsError ? Theme.deleting : Theme.fg4
      wrapMode: Text.Wrap
      font { family: Theme.fontFamily; pixelSize: Theme.fontXs }
    }

    RowLayout {
      spacing: 8

      Repeater {
        model: [
          { label: "Authenticate", primary: true, action: () => root.submit() },
          { label: "Cancel", primary: false, action: () => root.cancel() }
        ]

        Rectangle {
          required property var modelData
          Layout.preferredWidth: Math.max(80, buttonLabel.implicitWidth + 24)
          Layout.preferredHeight: 30
          radius: Theme.radiusMd
          opacity: modelData.primary && root.waiting ? 0.5 : 1
          color: modelData.primary
                 ? (buttonArea.containsMouse ? Qt.darker(Theme.accent, 1.15) : Theme.accent)
                 : (buttonArea.containsMouse ? Theme.focusBg1 : Theme.bg5)
          Behavior on color { ColorAnimation { duration: Theme.motionFast } }

          Text {
            id: buttonLabel
            anchors.centerIn: parent
            text: parent.modelData.label
            color: Theme.fg
            font { family: Theme.fontFamily; pixelSize: Theme.fontSm }
          }

          MouseArea {
            id: buttonArea
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            Accessible.role: Accessible.Button
            Accessible.name: parent.modelData.label
            onClicked: parent.modelData.action()
          }
        }
      }

      Item { Layout.fillWidth: true }
    }
  }
}
