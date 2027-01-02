import Quickshell
import Quickshell.Wayland
import QtQuick

// The window of the calendar and the weather, hanging under the island
PanelWindow {
  readonly property real dpi: Config.s.dpiScale
  readonly property real textDpi: dpi * Theme.textScale
  property real anchorY: 0
  property bool shown: false

  // niri has no animation for these windows
  property real fade: shown ? 1 : 0
  Behavior on fade { NumberAnimation { duration: Theme.motionBase } }
  contentItem.opacity: fade

  visible: fade > 0 && !LockController.locked
  WlrLayershell.layer: WlrLayershell.Overlay
  WlrLayershell.namespace: "ringo-popup"
  exclusionMode: ExclusionMode.Ignore

  anchors.top: true
  margins.top: anchorY

  color: "transparent"
}
