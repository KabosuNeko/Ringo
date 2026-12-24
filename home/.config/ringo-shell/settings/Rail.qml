import QtQuick
import QtQuick.Layouts
import qs

// A column of pages, icon and name; a page's `group` is named above the first of it.
ColumnLayout {
  id: rail

  required property var pages
  required property string current
  // the keyboard is on the pages (not inside one): the current page shows the focus outline
  property bool active: false
  signal picked(string id)

  spacing: 2
  // the rows fill the rail, the rail does not fill its row
  Layout.fillWidth: false

  Repeater {
    model: rail.pages
    ColumnLayout {
      id: entry
      required property var modelData
      // by id: the Repeater hands over a copy, which indexOf would not find
      readonly property int at: rail.pages.findIndex(p => p.id === modelData.id)
      spacing: 2

      T {
        visible: !!entry.modelData.group && (entry.at === 0 || rail.pages[entry.at - 1].group !== entry.modelData.group)
        topPadding: entry.at === 0 ? 0 : 10
        leftPadding: 10
        text: entry.modelData.group ?? ""
        color: Theme.fg4
        size: -2
      }

      Rectangle {
        readonly property var modelData: entry.modelData
        readonly property bool current: modelData.id === rail.current
        // as wide as the longest name: the column stretches every row to it
        implicitWidth: label.implicitWidth + 24
        Layout.fillWidth: true
        implicitHeight: 30
        radius: Theme.radiusMd
        color: current ? Theme.accent : hover.hovered ? Theme.chipBg : "transparent"

        T {
          id: label
          x: 10
          anchors.verticalCenter: parent.verticalCenter
          text: parent.modelData.icon + "   " + parent.modelData.name
          color: parent.current ? Theme.walBg : Theme.fg
        }
        HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
        TapHandler { onTapped: rail.picked(parent.modelData.id) }
        FocusRing { shown: rail.active && parent.current }
      }
    }
  }
  Item { Layout.fillHeight: true }
}
