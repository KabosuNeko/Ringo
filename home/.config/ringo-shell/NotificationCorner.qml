pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland

// Popups away from the island, in the corner Settings names: the newest farthest from the edge.
PanelWindow {
  id: window
  required property NotificationModule source
  required property real dpi
  readonly property string at: Config.s.notificationPosition
  readonly property bool top: at.startsWith("top")

  WlrLayershell.namespace: "ringo-popup"
  // the bar's strip stays free
  exclusionMode: ExclusionMode.Normal
  anchors { top: window.top; bottom: !window.top; left: at.endsWith("left"); right: at.endsWith("right") }
  margins { top: 8; bottom: 8; left: 8; right: 8 }
  color: "transparent"
  implicitWidth: Math.ceil(column.width * dpi)
  implicitHeight: Math.max(1, Math.ceil(column.implicitHeight * dpi))

  Column {
    id: column
    width: Config.s.notificationWidth
    spacing: 6
    scale: window.dpi
    transformOrigin: Item.TopLeft
    add: Transition { NumberAnimation { property: "opacity"; from: 0; to: 1; duration: Theme.motionBase } }
    move: Transition { NumberAnimation { property: "y"; duration: Theme.motionBase; easing.type: Theme.easeOut } }

    Repeater {
      // by id: a changed notification is a new object, and keeps its card
      model: ScriptModel {
        objectProp: "_id"
        values: window.top ? window.source.popups : window.source.popups.slice().reverse()
      }

      Rectangle {
        id: card
        required property var modelData
        width: column.width
        height: popup.implicitHeight + 20
        radius: Theme.radiusXl
        color: Theme.bg
        border.width: 1
        border.color: modelData.critical ? Theme.accent : Theme.chipBorder

        NotificationPopup {
          id: popup
          active: true
          width: card.width - 28
          notif: card.modelData
          onDismissRequested: window.source.dismiss(card.modelData._id)
        }
      }
    }
  }
}
