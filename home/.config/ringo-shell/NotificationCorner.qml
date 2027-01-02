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
  visible: source.current !== null || shownHeight > 0
  implicitWidth: Math.ceil(list.width * dpi)
  implicitHeight: Math.max(1, Math.ceil(shownHeight * dpi))

  // grows at once, shrinks when the cards have faded and moved
  property real shownHeight: 0
  Timer { id: shrink; interval: Theme.motionBase; onTriggered: window.shownHeight = list.contentHeight }

  ListView {
    id: list
    width: Config.s.notificationWidth
    height: parent.height / window.dpi
    scale: window.dpi
    transformOrigin: Item.TopLeft
    spacing: 6
    interactive: false
    cacheBuffer: 2000 // every card exists, so contentHeight is exact
    verticalLayoutDirection: window.top ? ListView.TopToBottom : ListView.BottomToTop
    onContentHeightChanged: {
      if (contentHeight > window.shownHeight) window.shownHeight = contentHeight
      shrink.restart()
    }

    populate: Transition { NumberAnimation { property: "opacity"; from: 0; to: 1; duration: Theme.motionBase } }
    add: populate
    remove: Transition { NumberAnimation { property: "opacity"; to: 0; duration: Theme.motionBase } }
    displaced: Transition {
      NumberAnimation { property: "y"; duration: Theme.motionBase; easing.type: Theme.easeOut }
      NumberAnimation { property: "opacity"; to: 1; duration: Theme.motionBase } // one still fading in
    }

    // by id: a changed notification is a new object, and keeps its card
    model: ScriptModel {
      objectProp: "_id"
      values: window.source.popups
    }

    delegate: Rectangle {
      id: card
      required property var modelData
      width: list.width
      height: popup.implicitHeight + 24
      radius: Theme.radiusXl
      color: Theme.bg
      border.width: 1
      border.color: modelData.critical ? Theme.accent : Theme.chipBorder

      NotificationPopup {
        id: popup
        anchors.centerIn: parent
        active: true
        width: card.width - 28
        notif: card.modelData
        onDismissRequested: window.source.dismiss(card.modelData._id)
      }
    }
  }
}
