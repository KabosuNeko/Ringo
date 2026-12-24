import QtQuick
import qs

// A panel's entrance and exit: fades while sliding `from` px (down from the bar by default).
// `shown` follows the panel's open flag; PanelLoader keeps the window loaded until the exit has played.
// replay() runs the entrance again: a page loaded into a panel that is already open.
Translate {
  id: root
  required property Item target
  property real from: -8
  property bool shown: true
  property int duration: 140
  function replay() { leave.stop(); enter.restart() }

  Component.onCompleted: enter.start()
  onShownChanged: {
    enter.stop(); leave.stop()
    ;(shown ? enter : leave).start()
  }

  property ParallelAnimation enter: ParallelAnimation {
    NumberAnimation { target: root; property: "y"; from: root.from; to: 0; duration: root.duration; easing.type: Easing.OutCubic }
    NumberAnimation { target: root.target; property: "opacity"; from: 0; to: 1; duration: root.duration }
  }
  property ParallelAnimation leave: ParallelAnimation {
    NumberAnimation { target: root; property: "y"; to: root.from; duration: 120; easing.type: Easing.InCubic }
    NumberAnimation { target: root.target; property: "opacity"; to: 0; duration: 120 }
  }
}
