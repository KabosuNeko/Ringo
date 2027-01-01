import Quickshell
import Quickshell.Wayland
import QtQuick

PanelWindow {
    WlrLayershell.layer: WlrLayershell.Background
    WlrLayershell.namespace: "ringo-backdrop"
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; left: true; right: true; bottom: true }
    color: "transparent"

    BlurredWallpaper { anchors.fill: parent }

    // contrast for floating workspaces in overview
    Rectangle {
        anchors.fill: parent
        color: Qt.alpha("black", 0.25)
    }
}
