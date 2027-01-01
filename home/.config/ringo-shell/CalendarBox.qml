import Quickshell
import Quickshell.Wayland
import QtQuick
import QtQuick.Layouts

// This month. clock is shell.qml's, resolved through the context chain
PanelWindow {
  readonly property real dpi: Config.s.dpiScale
  readonly property real textDpi: dpi * Theme.textScale
  property real anchorY: 0
  property bool shown: false
  readonly property int year: clock.date.getFullYear()
  readonly property int month: clock.date.getMonth()

  visible: shown && !LockController.locked
  WlrLayershell.layer: WlrLayershell.Overlay
  WlrLayershell.namespace: "ringo-popup"
  exclusionMode: ExclusionMode.Ignore

  anchors.top: true
  margins.top: anchorY

  implicitWidth: 225 * dpi
  implicitHeight: card.implicitHeight
  color: "transparent"

  Rectangle {
    id: card
    anchors.fill: parent
    implicitHeight: daysGrid.y + daysGrid.height + 12 * dpi
    color: Theme.bg
    radius: 18 * dpi

    RowLayout {
      id: calHeader
      anchors.top: parent.top
      anchors.left: parent.left
      anchors.right: parent.right
      anchors.margins: 12 * dpi
      anchors.topMargin: 8 * dpi
      height: 25 * dpi
      Item { Layout.fillWidth: true }
      Text {
        text: ["January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December"][month] + " " + year
        color: Theme.fg
        font { family: Theme.fontFamily; pixelSize: 11 * textDpi; weight: 600 }
        font.letterSpacing: 0.5
      }
      Item { Layout.fillWidth: true }
    }

    Grid {
      id: dayHeaders
      columns: 7
      anchors.top: calHeader.bottom
      anchors.topMargin: 6 * dpi
      anchors.horizontalCenter: parent.horizontalCenter
      columnSpacing: 4 * dpi
      Repeater {
        model: ["Su", "Mo", "Tu", "We", "Th", "Fr", "Sa"]
        Text {
          width: 25 * dpi; text: modelData; color: Theme.fg5
          font { family: Theme.fontFamily; pixelSize: 8 * textDpi; weight: 600 }
          font.letterSpacing: 0.5
          horizontalAlignment: Text.AlignHCenter
        }
      }
    }

    Grid {
      id: daysGrid
      columns: 7
      anchors.top: dayHeaders.bottom
      anchors.topMargin: 4 * dpi
      anchors.horizontalCenter: parent.horizontalCenter
      columnSpacing: 4 * dpi; rowSpacing: 2 * dpi
      Repeater {
        model: new Date(year, month, 1).getDay()
        Item { width: 26 * dpi; height: 22 * dpi }
      }
      Repeater {
        model: new Date(year, month + 1, 0).getDate()
        delegate: Rectangle {
          width: 26 * dpi; height: 22 * dpi; radius: 6 * dpi
          readonly property bool isToday: index + 1 === clock.date.getDate()
          color: isToday ? Theme.accent : "transparent"
          Text {
            anchors.centerIn: parent
            text: index + 1
            color: isToday ? Theme.bg : Theme.fg
            font { family: Theme.fontFamily; pixelSize: 9 * textDpi; weight: isToday ? 700 : 400 }
          }
        }
      }
    }
  }
}
