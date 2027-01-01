import QtQuick
import Quickshell
import Quickshell.Wayland

PanelWindow {
  id: window

  WlrLayershell.layer: WlrLayershell.Background
  WlrLayershell.namespace: "wallpaper"
  exclusionMode: ExclusionMode.Ignore
  anchors { top: true; left: true; right: true; bottom: true }
  color: "transparent"

  WallpaperImage {
    anchors.fill: parent
    mode: WallpaperController.mode
    source: WallpaperController.source
    desktop: {
      const all = Quickshell.screens
      const left = Math.min(...all.map(s => s.x)), top = Math.min(...all.map(s => s.y))
      return Qt.rect(left - window.screen.x, top - window.screen.y,
                     Math.max(...all.map(s => s.x + s.width)) - left,
                     Math.max(...all.map(s => s.y + s.height)) - top)
    }
    onFailed: if (WallpaperController.previewPath === "") WallpaperController.error = "cannot decode " + WallpaperController.path
  }
}
