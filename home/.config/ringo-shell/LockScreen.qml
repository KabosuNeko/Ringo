import Quickshell
import Quickshell.Wayland
import Quickshell.Services.UPower
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls

// ext-session-lock: the compositor keeps the screen locked even if the shell
// dies, so only the PAM path in LockController can open it. One surface per screen.
WlSessionLock {
  id: sessionLock
  locked: LockController.locked
  // only the count: notification text stays off the lock screen
  property int notificationCount: 0
  onSecureStateChanged: LockController.secured = sessionLock.secure

  WlSessionLockSurface {
    id: lockSurface
    color: Theme.walBg

    // lock surfaces get no compositor blur
    BlurredWallpaper { anchors.fill: parent; radius: Config.s.lockBlur }

    Rectangle {
      anchors.fill: parent
      color: Qt.rgba(0.08, 0.08, 0.10, Config.s.lockDim / 100)

      ColumnLayout {
        anchors.centerIn: parent
        spacing: 6

        Text {
          Layout.alignment: Qt.AlignHCenter
          visible: Config.s.lockClock
          text: Qt.formatDateTime(clock.date, "hh:mm")
          color: Theme.fg
          font.family: Theme.fontFamily
          font.pixelSize: 72
          font.weight: Font.Light
          style: Text.Sunken
        }

        Text {
          Layout.alignment: Qt.AlignHCenter
          visible: Config.s.lockClock
          text: Qt.formatDateTime(clock.date, "dddd, d MMMM yyyy")
          color: Theme.fg5
          font.family: Theme.fontFamily
          font.pixelSize: Theme.fontXl
        }

        Text {
          Layout.alignment: Qt.AlignHCenter
          Layout.maximumWidth: lockSurface.width * 0.8
          visible: text !== ""
          text: Config.s.lockMessage
          textFormat: Text.PlainText
          color: Theme.fg4
          font.family: Theme.fontFamily
          font.pixelSize: Theme.fontXl
          elide: Text.ElideRight
        }

        // now playing, with the one control that needs no unlock
        RowLayout {
          Layout.alignment: Qt.AlignHCenter
          Layout.topMargin: 12
          visible: Media.hasPlayer
          spacing: 8

          Text {
            Layout.alignment: Qt.AlignVCenter
            text: Media.playing ? "󰏤" : "󰐊"
            color: Theme.fg
            font.family: Theme.nerdFontFamily
            font.pixelSize: Theme.fontLg
            MouseArea {
              anchors.fill: parent
              anchors.margins: -6
              cursorShape: Qt.PointingHandCursor
              Accessible.role: Accessible.Button
              Accessible.name: Media.playing ? "Pause" : "Play"
              onClicked: Media.playPause()
            }
          }
          // sized to the text so the row stays centred; long titles elide at the cap
          Text {
            Layout.alignment: Qt.AlignVCenter
            Layout.maximumWidth: 380
            text: Media.artist !== "" ? Media.track + " · " + Media.artist : Media.track
            textFormat: Text.PlainText
            color: Theme.fg5
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontMd
            elide: Text.ElideRight
          }
        }

        Text {
          readonly property var battery: UPower.displayDevice
          readonly property bool hasBattery: battery.ready && battery.isLaptopBattery && battery.isPresent
          readonly property var parts: {
            const out = []
            if (hasBattery) out.push("󰁹 " + Math.round(battery.percentage * 100) + "%")
            if (sessionLock.notificationCount > 0)
              out.push("󰂚 " + sessionLock.notificationCount)
            return out
          }
          Layout.alignment: Qt.AlignHCenter
          visible: parts.length > 0
          text: parts.join("    ")
          color: Theme.fg5
          font.family: Theme.nerdFontFamily
          font.pixelSize: Theme.fontMd
        }

        TextField {
          id: passField
          Layout.alignment: Qt.AlignHCenter
          Layout.topMargin: 24
          implicitWidth: 260
          implicitHeight: 44
          // input neutralised while a PAM conversation is in flight so a second Enter cannot queue
          enabled: !LockController.authenticating
          placeholderText: LockController.authenticating ? "Checking…" : LockController.fingerprint ? "Password or finger" : "Password"
          echoMode: TextInput.Password
          color: Theme.fg
          placeholderTextColor: Theme.fg5
          font.family: Theme.fontFamily
          font.pixelSize: Theme.fontXl
          horizontalAlignment: TextInput.AlignHCenter
          transform: Translate { id: shakeOffset }
          background: Rectangle {
            radius: Theme.radiusLg
            color: Theme.bg2
            border.width: passField.activeFocus ? 1 : 0
            border.color: Theme.accent
          }

          onAccepted: {
            if (passField.text.length === 0) return
            errorText.visible = false
            // Async: the outcome arrives via LockController.unlockResult().
            LockController.tryUnlock(passField.text)
            passField.clear()
          }
        }

        Text {
          id: errorText
          Layout.alignment: Qt.AlignHCenter
          visible: false
          text: "Incorrect password"
          horizontalAlignment: Text.AlignHCenter
          color: Theme.deleting
          font.family: Theme.fontFamily
          font.pixelSize: Theme.fontLg
        }



        RowLayout {
          Layout.alignment: Qt.AlignHCenter
          Layout.topMargin: 12
          spacing: 12

          Rectangle {
            implicitWidth: 110
            implicitHeight: 32
            radius: Theme.radiusMd
            color: shutdownHover.containsMouse ? Theme.bg5 : Theme.bg2
            Behavior on color { ColorAnimation { duration: Theme.motionFast } }
            border.width: 1
            border.color: Theme.bg5

            RowLayout {
              anchors.centerIn: parent
              spacing: 6
              Text {
                text: "󰐥" // same as PowerMenu shutdown
                color: Theme.fg
                font.family: Theme.nerdFontFamily
                font.pixelSize: Theme.fontMd
              }
              Text {
                text: "Shutdown"
                color: Theme.fg
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontMd
              }
            }

            MouseArea {
              id: shutdownHover
              anchors.fill: parent
              cursorShape: Qt.PointingHandCursor
              hoverEnabled: true
              onClicked: NiriController.powerOff()
            }
          }

          Rectangle {
            implicitWidth: 110
            implicitHeight: 32
            radius: Theme.radiusMd
            color: rebootHover.containsMouse ? Theme.bg5 : Theme.bg2
            Behavior on color { ColorAnimation { duration: Theme.motionFast } }
            border.width: 1
            border.color: Theme.bg5

            RowLayout {
              anchors.centerIn: parent
              spacing: 6
              Text {
                text: "󰜉" // same as PowerMenu reboot
                color: Theme.fg
                font.family: Theme.nerdFontFamily
                font.pixelSize: Theme.fontMd
              }
              Text {
                text: "Restart"
                color: Theme.fg
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontMd
              }
            }

            MouseArea {
              id: rebootHover
              anchors.fill: parent
              cursorShape: Qt.PointingHandCursor
              hoverEnabled: true
              onClicked: NiriController.reboot()
            }
          }
        }
      }
    }

    SystemClock {
      id: clock
      precision: SystemClock.Minutes
    }

    // PAM runs in the background; the outcome lands here.
    Connections {
      target: LockController
      function onUnlockResult(success, message) {
        if (success) {
          errorText.visible = false
        } else {
          // PAM's own words when it has them, e.g. faillock's "account is locked"
          errorText.text = message.length > 0 ? message : "Incorrect password"
          errorText.visible = true
          shakeAnim.restart()
          passField.forceActiveFocus()
        }
      }
    }

    SequentialAnimation {
      id: shakeAnim
      NumberAnimation { target: shakeOffset; property: "x"; to: 8; duration: Theme.motionInstant }
      NumberAnimation { target: shakeOffset; property: "x"; to: -8; duration: Theme.motionInstant }
      NumberAnimation { target: shakeOffset; property: "x"; to: 8; duration: Theme.motionInstant }
      NumberAnimation { target: shakeOffset; property: "x"; to: 0; duration: Theme.motionInstant }
    }

    // surfaces are created on lock and destroyed on unlock
    Component.onCompleted: passField.forceActiveFocus()
  }
}
