import QtQuick
import qs

// A page's entrance: fades in while sliding `from` px. replay() runs it again for the next page.
Translate {
  id: root
  required property Item target
  property real from: -8
  property int duration: Theme.motionBase
  function replay() { enter.restart() }

  Component.onCompleted: enter.start()

  property ParallelAnimation enter: ParallelAnimation {
    NumberAnimation { target: root; property: "y"; from: root.from; to: 0; duration: root.duration; easing.type: Easing.OutCubic }
    NumberAnimation { target: root.target; property: "opacity"; from: 0; to: 1; duration: root.duration }
  }
}
