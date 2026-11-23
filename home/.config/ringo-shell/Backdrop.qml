import Quickshell
import Quickshell.Wayland
import QtQuick
import IslandBackend

PanelWindow {
    id: backdropWindow

    WlrLayershell.layer: WlrLayershell.Background
    WlrLayershell.namespace: "ringo-backdrop"
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; left: true; right: true; bottom: true }
    implicitWidth: Screen.width
    implicitHeight: Screen.height
    color: "transparent"

    function reloadImage() {
        backdropImg.source = "file://" + Quickshell.env("HOME") + "/.cache/wal/wallpaper_blurred.jpg?t=" + Date.now()
    }

    // the backend emits once the blurred file is fully written
    Connections {
        target: WallpaperController
        function onBackdropChanged(): void { backdropWindow.reloadImage() }
    }

    Image {
        id: backdropImg
        anchors.fill: parent
        fillMode: Image.PreserveAspectCrop
        cache: false
        asynchronous: true
        // the blur already works at a quarter of the screen (WallpaperController::runBlur):
        // a full-size texture would hold 16x the pixels for the same look
        sourceSize: Qt.size(Math.ceil(Screen.width / 4), Math.ceil(Screen.height / 4))
        source: "file://" + Quickshell.env("HOME") + "/.cache/wal/wallpaper_blurred.jpg"
    }

    // contrast for floating workspaces in overview
    Rectangle {
        anchors.fill: parent
        color: Qt.rgba(0, 0, 0, 0.25)
    }
}
