import QtQuick
import QtQuick.Layouts
import Quickshell.Io
import Quickshell.Services.Pipewire
import IslandBackend

// SettingsPanel sub-surface; reads panel state through `panel`, its creation context.
ColumnLayout {
  id: streamsPage
  property alias repeater: streamsRepeater
  property alias list: streamsList

  anchors.fill: parent
  spacing: 2
  visible: panel.page === "streams"

  Text {
    Layout.fillWidth: true
    Layout.leftMargin: 10
    text: "Click a row to mute; use -/+ or Left/Right for volume."
    color: Theme.fg5
    font { family: Theme.fontFamily; pixelSize: Theme.fontXs }
    elide: Text.ElideRight
  }

  Flickable {
    id: streamsList

    Layout.fillWidth: true
    Layout.fillHeight: true
    clip: true
    boundsBehavior: Flickable.StopAtBounds
    contentHeight: streamsColumn.implicitHeight
    contentWidth: width

    Column {
      id: streamsColumn
      width: streamsList.width
      spacing: 2

      Repeater {
        id: streamsRepeater
        model: audioModel.streamNodes

        delegate: Rectangle {
          id: streamRow

          readonly property int rowIndex: panel.listHeaderRows + index
          readonly property string rowKey: String(modelData.id)
          readonly property bool isSelected: panel.selectedKey.length > 0
                                             && panel.selectedKey === rowKey

          width: streamsColumn.width
          height: 34
          radius: Theme.radiusLg
          color: streamRow.isSelected || streamHover.hovered ? Theme.bg5 : "transparent"
          border.width: streamRow.isSelected ? 1 : 0
          border.color: Theme.accent

          Behavior on color { ColorAnimation { duration: Theme.motionFast } }

          function activate(): void {
            panel.selectRow(streamRow.rowIndex)
            audioModel.toggleStreamMute(modelData)
          }

          HoverHandler { id: streamHover }

          MouseArea {
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: streamRow.activate()
          }

          RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 10
            anchors.rightMargin: 10
            spacing: 6

            Text {
              text: modelData.audio.muted ? "\uf026" : "\uf001"
              color: streamRow.isSelected ? Theme.accent : Theme.fg4
              font { family: Theme.nerdFontFamily; pixelSize: Theme.fontMd }
            }

            Text {
              Layout.fillWidth: true
              text: audioModel.streamLabel(modelData)
              color: Theme.fg
              font { family: Theme.fontFamily; pixelSize: Theme.fontXs; weight: 500 }
              elide: Text.ElideRight
            }

            Rectangle {
              Layout.preferredWidth: 20
              Layout.preferredHeight: 20
              radius: Theme.radiusSm
              color: minusHover.hovered ? Theme.chipBgHover : Theme.chipBg

              Text {
                anchors.centerIn: parent
                text: "-"
                color: Theme.fg4
                font { family: Theme.fontFamily; pixelSize: Theme.fontSm; weight: 600 }
              }

              HoverHandler { id: minusHover }
              MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                  panel.selectRow(streamRow.rowIndex)
                  audioModel.adjustStreamVolume(modelData, -1)
                }
              }
            }

            Rectangle {
              Layout.preferredWidth: 20
              Layout.preferredHeight: 20
              radius: Theme.radiusSm
              color: plusHover.hovered ? Theme.chipBgHover : Theme.chipBg

              Text {
                anchors.centerIn: parent
                text: "+"
                color: Theme.fg4
                font { family: Theme.fontFamily; pixelSize: Theme.fontSm; weight: 600 }
              }

              HoverHandler { id: plusHover }
              MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                  panel.selectRow(streamRow.rowIndex)
                  audioModel.adjustStreamVolume(modelData, 1)
                }
              }
            }

            Text {
              Layout.preferredWidth: 34
              text: audioModel.audioVolume(modelData)
              color: streamRow.isSelected ? Theme.accent : Theme.fg4
              horizontalAlignment: Text.AlignRight
              font { family: Theme.fontFamily; pixelSize: Theme.fontXs }
            }
          }
        }
      }
    }

    Text {
      visible: streamsRepeater.count === 0
      x: 0
      y: streamsList.contentY
      width: streamsList.width
      height: streamsList.height
      horizontalAlignment: Text.AlignHCenter
      verticalAlignment: Text.AlignVCenter
      text: "No application streams"
      color: Theme.fg4
      font { family: Theme.fontFamily; pixelSize: Theme.fontXs }
    }
  }
}
