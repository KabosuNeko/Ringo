import QtQuick

// One output's share of the wallpaper.
Item {
  id: root
  clip: true

  required property string mode
  required property string source
  // the whole desktop relative to this output, which "spread" covers with one image
  property rect desktop: Qt.rect(0, 0, width, height)
  readonly property bool spread: mode === "spread"

  signal failed

  Image {
    x: root.spread ? root.desktop.x : 0
    y: root.spread ? root.desktop.y : 0
    width: root.spread ? root.desktop.width : root.width
    height: root.spread ? root.desktop.height : root.height
    fillMode: ({
      fit: Image.PreserveAspectFit, stretch: Image.Stretch, tile: Image.Tile
    })[root.mode] ?? Image.PreserveAspectCrop
    horizontalAlignment: root.mode === "tile" ? Image.AlignLeft : Image.AlignHCenter
    verticalAlignment: root.mode === "tile" ? Image.AlignTop : Image.AlignVCenter
    // never decode more pixels than the output shows; tile repeats the image at its own size
    sourceSize: root.mode === "tile" ? undefined
      : Qt.size(Math.ceil(width * Screen.devicePixelRatio), Math.ceil(height * Screen.devicePixelRatio))
    source: root.width > 0 && root.height > 0 ? root.source : ""
    asynchronous: true
    cache: false
    onStatusChanged: if (status === Image.Error) root.failed()

    opacity: status === Image.Ready ? 1 : 0
    Behavior on opacity { NumberAnimation { duration: Theme.motionSlow; easing.type: Theme.easeOut } }
  }
}
