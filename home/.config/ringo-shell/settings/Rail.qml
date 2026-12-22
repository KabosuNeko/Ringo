import QtQuick
import QtQuick.Layouts
import qs

// A column of pages (control center, settings): icons, or icons and names with `labels`;
// the last `pinned` pages sit apart at the bottom. With labels, a page's `group` is named above the first of it.
// `hovered` is the id under the pointer, so the owner can name it in its header.
ColumnLayout {
  id: rail

  required property var pages
  required property string current
  property int pinned: 0
  property bool labels: false
  // the keyboard is on the pages (not inside one): the current page shows the focus outline
  property bool active: false
  property string hovered: ""
  signal picked(string id)

  spacing: 2
  // the rows fill the rail, the rail does not fill its row
  Layout.fillWidth: false

  Repeater { model: rail.pages.slice(0, rail.pages.length - rail.pinned); delegate: button }
  Item { Layout.fillHeight: true }
  Repeater { model: rail.pinned > 0 ? rail.pages.slice(-rail.pinned) : []; delegate: button }

  Component {
    id: button
    ColumnLayout {
      id: entry
      required property var modelData
      // by id: the Repeater hands over a copy, which indexOf would not find
      readonly property int at: rail.pages.findIndex(p => p.id === modelData.id)
      spacing: 2

      T {
        visible: rail.labels && !!entry.modelData.group && (entry.at === 0 || rail.pages[entry.at - 1].group !== entry.modelData.group)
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
        implicitWidth: rail.labels ? label.implicitWidth + 24 : 32
        Layout.fillWidth: true
        implicitHeight: rail.labels ? 30 : 32
        radius: Theme.radiusMd
        color: current ? Theme.accent : hover.hovered ? Theme.chipBg : "transparent"

        T {
          id: label
          x: rail.labels ? 10 : (parent.width - width) / 2
          anchors.verticalCenter: parent.verticalCenter
          text: rail.labels ? parent.modelData.icon + "   " + parent.modelData.name : parent.modelData.icon
          size: rail.labels ? 0 : 2
          color: parent.current ? Theme.walBg : Theme.fg
        }
        HoverHandler {
          id: hover
          cursorShape: Qt.PointingHandCursor
          onHoveredChanged: rail.hovered = hovered ? parent.modelData.id : rail.hovered === parent.modelData.id ? "" : rail.hovered
        }
        TapHandler { onTapped: rail.picked(parent.modelData.id) }
        FocusRing { shown: rail.active && parent.current }
      }
    }
  }
}
