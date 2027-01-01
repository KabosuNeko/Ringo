import Quickshell.Widgets
import QtQuick
import QtQuick.Layouts
import Qt.labs.folderlistmodel

Rectangle {
  id: wallpaperPopup
  property bool shown: false
  anchors.fill: parent

  onShownChanged: if (shown) start()

  color: Theme.bg
  radius: Theme.radiusXl
  visible: opacity > 0
  opacity: shown ? 1 : 0
  signal closeRequested()

  // on the wallpaper in use; every way out but choose() puts it back
  function start(): void {
    if (wallpaperModel.status !== FolderListModel.Ready) return
    wallGrid.currentIndex = Math.max(0, wallpaperModel.indexOf(WallpaperController.fileUrl(WallpaperController.path)))
    wallGrid.positionViewAtIndex(wallGrid.currentIndex, GridView.Center)
    wallGrid.ready = true
  }
  function choose(): void {
    browse.stop()
    const path = count > 0 ? wallpaperModel.get(wallGrid.currentIndex, "filePath") : ""
    if (path) {
      WallpaperController.preview(path)
      WallpaperController.apply(path)
    }
    if (Config.wsCloseOnWallpaperSet) closeRequested()
  }
  Component.onDestruction: WallpaperController.endPreview()

  // for a folder that is not there the model is Null, or lists the one the shell runs in
  readonly property bool missing: wallpaperModel.status === FolderListModel.Null || wallpaperModel.folder.toString() !== Qt.url(wallpaperModel.wanted).toString()
  readonly property int count: missing ? 0 : wallpaperModel.count

  // once browsing pauses: a large picture and its colours take a moment
  Timer {
    id: browse
    interval: 200
    onTriggered: WallpaperController.preview(wallpaperModel.get(wallGrid.currentIndex, "filePath"))
  }

  // the host focuses this item; the grid hands Escape and Enter back (an ItemView keeps every key it gets)
  function focusGrid(): void { if (activeFocus && count > 0) wallGrid.forceActiveFocus() }
  onActiveFocusChanged: focusGrid()
  onCountChanged: focusGrid()
  Keys.onEscapePressed: closeRequested()
  Keys.onReturnPressed: choose()
  Keys.onEnterPressed: choose()

  FolderListModel {
    id: wallpaperModel
    readonly property string wanted: WallpaperController.fileUrl(Config.wallpapersDir) + "/"
    folder: wanted
    nameFilters: ["*.jpg", "*.jpeg", "*.png", "*.webp"]
    showDirs: false
    caseSensitive: false
    sortField: FolderListModel.Name

    onStatusChanged: if (wallpaperPopup.shown) wallpaperPopup.start()
  }

  ColumnLayout {
    anchors.fill: parent
    anchors.margins: 8
    spacing: 15

    Text {
      visible: wallpaperModel.status !== FolderListModel.Loading && wallpaperPopup.count === 0
      Layout.fillWidth: true
      Layout.fillHeight: true
      horizontalAlignment: Text.AlignHCenter
      verticalAlignment: Text.AlignVCenter
      wrapMode: Text.WordWrap
      color: Theme.warning
      text: (wallpaperPopup.missing ? "No such folder:\n" : "No pictures in\n") + Config.wallpapersDir
            + "\nThe folder is set in Settings > Appearance."
      font { family: Theme.fontFamily; pixelSize: Theme.fontMd }
    }

    GridView {
      id: wallGrid
      property bool ready: false
      onCurrentIndexChanged: if (ready) browse.restart()
      visible: wallpaperPopup.count > 0
      Layout.fillWidth: true
      Layout.fillHeight: true
      cellWidth: width / 3
      cellHeight: 105
      clip: true
      model: wallpaperModel
      boundsBehavior: Flickable.StopAtBounds
      Keys.forwardTo: wallpaperPopup
      keyNavigationEnabled: true
      keyNavigationWraps: true

      delegate: Item {
        id: cell
        width: wallGrid.cellWidth
        height: wallGrid.cellHeight
        property string wallUrl: WallpaperController.fileUrl(filePath)
        property bool isCurrent: GridView.isCurrentItem

        Component.onCompleted: {
          if (Config.wsAnimation) {
            entryAnim.start()
          }
        }
        opacity: 1

        NumberAnimation {
          id: entryAnim
          target: cell
          property: "opacity"
          from: 0
          to: 1
          duration: Theme.motionFast
          easing.type: Theme.easeOut
        }

        Rectangle {
          anchors.fill: parent
          anchors.margins: 5
          radius: Theme.radiusLg
          color: Theme.bg4
          border.width: cell.isCurrent ? 1 : 0
          border.color: Theme.borderBg

          ClippingRectangle {
            anchors.fill: parent
            anchors.margins: 2
            radius: Theme.radiusMd
            color: "transparent"

            Image {
              id: preview
              anchors.fill: parent
              source: wallUrl
              fillMode: Image.PreserveAspectCrop
              asynchronous: true
              // thumbnails need not stay decoded while the switcher is closed
              cache: false
              sourceSize.width: 200
              sourceSize.height: 150
            }

            // the only place an undecodable wallpaper is reported
            Text {
              anchors.centerIn: parent
              visible: preview.status === Image.Error
              text: "\uf071  Unreadable"
              color: Theme.warning
              font { family: Theme.fontFamily; pixelSize: Theme.fontXs }
            }

            Rectangle {
              anchors.fill: parent
              color: mouseArea.containsMouse ? "white" : "transparent"
              opacity: mouseArea.containsMouse ? 0.06 : 0
              Behavior on opacity { NumberAnimation { duration: Theme.motionFast } }
            }

            Rectangle {
              anchors.left: parent.left
              anchors.right: parent.right
              anchors.bottom: parent.bottom
              height: 32
              opacity: (mouseArea.containsMouse || cell.isCurrent) ? 1 : 0
              Behavior on opacity { NumberAnimation { duration: Theme.motionSlow } }
              gradient: Gradient {
                GradientStop { position: 0.0; color: "#00000000" }
                GradientStop { position: 1.0; color: "#cc000000" }
              }

              Text {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                anchors.margins: 8
                text: fileBaseName
                textFormat: Text.PlainText
                color: "white"
                elide: Text.ElideMiddle
                font { family: Theme.fontFamily; pixelSize: Theme.fontXs }
              }
            }
          }
        }

        MouseArea {
          id: mouseArea
          anchors.fill: parent
          hoverEnabled: true
          cursorShape: Qt.PointingHandCursor
          // the first click looks at it, a second keeps it
          onClicked: cell.isCurrent ? wallpaperPopup.choose() : wallGrid.currentIndex = index
        }
      }
    }
  }
}
