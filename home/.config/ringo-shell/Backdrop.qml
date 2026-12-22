import Quickshell
import Quickshell.Wayland
import QtQuick

PanelWindow {
    id: backdropWindow

    WlrLayershell.layer: WlrLayershell.Background
    WlrLayershell.namespace: "ringo-backdrop"
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; left: true; right: true; bottom: true }
    implicitWidth: Screen.width
    implicitHeight: Screen.height
    color: "transparent"

    BlurredWallpaper { anchors.fill: parent }

    // contrast for floating workspaces in overview
    Rectangle {
        anchors.fill: parent
        color: Qt.rgba(0, 0, 0, 0.25)
    }
}
