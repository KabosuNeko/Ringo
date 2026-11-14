import QtQuick
import QtQuick.Layouts
import Quickshell.Io
import Quickshell.Services.Pipewire
import IslandBackend

// SettingsPanel sub-surface; reads panel state through `panel`, its creation context.
ColumnLayout {
  id: audioPage
  property alias repeater: audioRepeater
  property alias list: audioList

  anchors.fill: parent
  spacing: 2
  visible: panel.page === "audioout" || panel.page === "audioin"

  Flickable {
    id: audioList

    Layout.fillWidth: true
    Layout.fillHeight: true
    clip: true
    boundsBehavior: Flickable.StopAtBounds
    contentHeight: audioColumn.implicitHeight
    contentWidth: width

    Column {
      id: audioColumn
      width: audioList.width
      spacing: 2

      Repeater {
        id: audioRepeater
        model: panel.page === "audioin" ? audioModel.inputNodes : audioModel.outputNodes

        delegate: Rectangle {
          id: audioRow

          readonly property int rowIndex: panel.listHeaderRows + index
          // the node name is stable across the model reordering
          readonly property string rowKey: modelData.name
          readonly property bool isDefault:
            panel.page === "audioin"
              ? (Pipewire.defaultAudioSource !== null
                 && Pipewire.defaultAudioSource.name === modelData.name)
              : (Pipewire.defaultAudioSink !== null
                 && Pipewire.defaultAudioSink.name === modelData.name)
          readonly property bool isSelected: panel.selectedKey.length > 0
                                             && panel.selectedKey === rowKey

          width: audioColumn.width
          height: 32
          radius: Theme.radiusLg
          color: audioRow.isSelected || audioHover.hovered ? Theme.bg5 : "transparent"
          border.width: audioRow.isSelected ? 1 : 0
          border.color: Theme.accent

          Behavior on color { ColorAnimation { duration: Theme.motionFast } }

          function activate(): void {
            panel.selectRow(audioRow.rowIndex)
            audioModel.setAudioDefault(modelData)
          }

          HoverHandler { id: audioHover }

          MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: audioRow.activate()
          }

          RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 10
            anchors.rightMargin: 10
            spacing: 8

            Text {
              text: modelData.isSink ? "\uf028" : "\uf130"
              color: audioRow.isDefault || audioRow.isSelected ? Theme.accent : Theme.fg4
              font { family: Theme.nerdFontFamily; pixelSize: Theme.fontMd }
            }

            Text {
              Layout.fillWidth: true
              text: audioModel.audioLabel(modelData)
              color: Theme.fg
              font { family: Theme.fontFamily; pixelSize: Theme.fontXs; weight: audioRow.isDefault ? 600 : 500 }
              elide: Text.ElideRight
            }

            Text {
              text: audioRow.isDefault ? "Default" : audioModel.audioVolume(modelData)
              color: audioRow.isDefault ? Theme.accent : Theme.fg4
              font { family: Theme.fontFamily; pixelSize: Theme.fontXs }
            }
          }
        }
      }
    }

    // An empty list body must not read as broken. Pinned to the viewport
    // (contentItem scrolls with contentY), so it stays centred while empty.
    Text {
      visible: audioRepeater.count === 0
      x: 0
      y: audioList.contentY
      width: audioList.width
      height: audioList.height
      horizontalAlignment: Text.AlignHCenter
      verticalAlignment: Text.AlignVCenter
      text: panel.page === "audioin" ? "No input devices found" : "No output devices found"
      color: Theme.fg4
      font { family: Theme.fontFamily; pixelSize: Theme.fontXs }
    }
  }

  Text {
    visible: audioModel.audioError.length > 0
    Layout.fillWidth: true
    Layout.leftMargin: 10
    text: audioModel.audioError
    color: Theme.deleting
    font { family: Theme.fontFamily; pixelSize: Theme.fontXs }
    wrapMode: Text.WordWrap
  }
}
