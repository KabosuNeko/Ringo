import QtQuick
import QtQuick.Effects

Item {
  Image {
    id: image
    anchors.fill: parent
    visible: false
    fillMode: Image.PreserveAspectCrop
    asynchronous: true
    // the blur hides the detail a full-size texture would hold
    sourceSize: Qt.size(Math.ceil(width / 4), Math.ceil(height / 4))
    source: width > 0 && height > 0 ? WallpaperController.source : ""
  }

  MultiEffect {
    anchors.fill: parent
    source: image
    visible: image.status === Image.Ready
    autoPaddingEnabled: false
    blurEnabled: true
    blur: 1
    blurMax: 64
  }
}
