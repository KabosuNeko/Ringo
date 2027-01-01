import Quickshell
import Quickshell.Wayland
import QtQuick

// The window of the calendar and the weather, hanging under the island
PanelWindow {
  readonly property real dpi: Config.s.dpiScale
  readonly property real textDpi: dpi * Theme.textScale
  property real anchorY: 0
  property bool shown: false

  visible: shown && !LockController.locked
  WlrLayershell.layer: WlrLayershell.Overlay
  WlrLayershell.namespace: "ringo-popup"
  exclusionMode: ExclusionMode.Ignore

  anchors.top: true
  margins.top: anchorY

  color: "transparent"
}
