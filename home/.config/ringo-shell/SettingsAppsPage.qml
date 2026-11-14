import QtQuick
import QtQuick.Layouts
import Quickshell.Io
import Quickshell.Services.Pipewire
import IslandBackend

// SettingsPanel sub-surface; reads panel state through `panel`, its creation context.
ColumnLayout {
  id: appsPage
  property alias repeater: appsRepeater
  property alias list: appsList

  anchors.fill: parent
  spacing: 2
  visible: panel.page === "apps"

  Flickable {
    id: appsList

    Layout.fillWidth: true
    Layout.fillHeight: true
    clip: true
    boundsBehavior: Flickable.StopAtBounds
    contentHeight: appsColumn.implicitHeight
    contentWidth: width

    Column {
      id: appsColumn
      width: appsList.width
      spacing: 2

      Repeater {
        id: appsRepeater
        model: appsModel.appRows

        delegate: Rectangle {
          id: appRow

          readonly property int rowIndex: panel.listHeaderRows + index
          // nothing to switch to while gio has not answered, or when the
          // type has no installed handler at all
          readonly property bool rowEnabled: !modelData.loading
                                             && modelData.candidates.length > 0
          readonly property string rowKey: modelData.mime
          readonly property bool isSelected: panel.selectedKey.length > 0
                                             && panel.selectedKey === rowKey

          width: appsColumn.width
          height: 32
          radius: Theme.radiusLg
          opacity: appRow.rowEnabled ? 1 : 0.45
          color: appRow.rowEnabled && (appRow.isSelected || appHover.hovered)
                 ? Theme.bg5 : "transparent"
          border.width: appRow.isSelected ? 1 : 0
          border.color: Theme.accent

          Behavior on color { ColorAnimation { duration: Theme.motionFast } }

          function activate(): void {
            if (!appRow.rowEnabled) return
            panel.selectRow(appRow.rowIndex)
            appsModel.cycleDefaultApp(index)
          }

          HoverHandler { id: appHover }

          MouseArea {
            anchors.fill: parent
            cursorShape: appRow.rowEnabled ? Qt.PointingHandCursor : Qt.ArrowCursor
            enabled: appRow.rowEnabled
            onClicked: appRow.activate()
          }

          RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 10
            anchors.rightMargin: 10
            spacing: 8

            Text {
              text: modelData.icon
              color: appRow.isSelected ? Theme.accent : Theme.fg4
              font { family: Theme.nerdFontFamily; pixelSize: Theme.fontMd }
            }

            Text {
              Layout.fillWidth: true
              text: modelData.label
              color: Theme.fg
              font { family: Theme.fontFamily; pixelSize: Theme.fontXs; weight: 500 }
              elide: Text.ElideRight
            }

            Text {
              Layout.maximumWidth: 190
              text: appsModel.appValue(modelData)
              color: Theme.fg4
              font { family: Theme.fontFamily; pixelSize: Theme.fontXs }
              elide: Text.ElideMiddle
            }
          }
        }
      }
    }
  }

  Text {
    visible: appsModel.appsError.length > 0
    Layout.fillWidth: true
    Layout.leftMargin: 10
    text: appsModel.appsError
    color: Theme.deleting
    font { family: Theme.fontFamily; pixelSize: Theme.fontXs }
    wrapMode: Text.WordWrap
  }
}
