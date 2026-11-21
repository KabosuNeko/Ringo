import Quickshell
import Quickshell.Wayland
import IslandBackend
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls

// ext-session-lock: the compositor keeps the screen locked even if the shell
// dies, so only the PAM path in LockController can open it. One surface per screen.
WlSessionLock {
  id: sessionLock
  locked: LockController.locked
  // secure = the compositor has drawn the lock on every output
  onSecureStateChanged: if (sessionLock.secure) LockController.lockSecured()

  WlSessionLockSurface {
    id: lockSurface
    color: Theme.walBg

    // lock surfaces get no compositor blur; the pre-blurred wallpaper stands in
    Image {
      anchors.fill: parent
      fillMode: Image.PreserveAspectCrop
      asynchronous: true
      // pre-blurred at a quarter of the screen; Backdrop.qml loads it the same way
      sourceSize: Qt.size(Math.ceil(lockSurface.width / 4), Math.ceil(lockSurface.height / 4))
      source: "file://" + Quickshell.env("HOME") + "/.cache/wal/wallpaper_blurred.jpg"
    }

    Rectangle {
      anchors.fill: parent
      color: Qt.rgba(0.08, 0.08, 0.10, 0.6)

      ColumnLayout {
        anchors.centerIn: parent
        spacing: 6

        Text {
          Layout.alignment: Qt.AlignHCenter
          text: Qt.formatDateTime(clock.date, "hh:mm")
          color: Theme.fg
          font.family: Theme.fontFamily
          font.pixelSize: 72
          font.weight: Font.Light
          style: Text.Sunken
        }

        Text {
          Layout.alignment: Qt.AlignHCenter
          text: Qt.formatDateTime(clock.date, "dddd, d MMMM yyyy")
          color: Theme.fg5
          font.family: Theme.fontFamily
          font.pixelSize: Theme.fontXl
        }

        TextField {
          id: passField
          Layout.alignment: Qt.AlignHCenter
          Layout.topMargin: 24
          implicitWidth: 260
          implicitHeight: 44
          // input neutralised while a PAM conversation is in flight so a second Enter cannot queue
          enabled: !LockController.authenticating
          placeholderText: LockController.authenticating ? "Checking…" : "Password"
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

    // PAM runs on a worker thread; the outcome lands here on the GUI thread.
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
