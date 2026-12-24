import QtQuick
import QtQuick.Controls
import qs

// A dropdown: shows the current choice, opens a list (searchable when long).
// options: strings, or { value, label } objects
Rectangle {
  id: root

  property var options: []
  property var current
  property string placeholder: "Choose…"
  signal picked(var value)

  readonly property var items: options.map(o => typeof o === "object" ? o : { value: o, label: String(o) })
  readonly property var chosen: items.find(i => i.value === current)

  implicitWidth: 220
  // Setting stretches it to its share of the row
  readonly property bool stretches: true
  implicitHeight: 26
  radius: Theme.radiusMd
  color: hover.hovered ? Theme.chipBgHover : Theme.chipBg

  T {
    anchors { left: parent.left; right: arrow.left; leftMargin: 8; rightMargin: 6; verticalCenter: parent.verticalCenter }
    text: root.chosen ? root.chosen.label : (root.current !== undefined && root.current !== "" ? String(root.current) : root.placeholder)
    color: root.chosen || root.current ? Theme.fg : Theme.fg4
  }
  T {
    id: arrow
    anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
    text: "󰅀"
    color: Theme.fg4
  }

  HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
  Press {
    onActivated: {
      search.text = ""
      list.currentIndex = list.model.findIndex(i => i.value === root.current)
      popup.open()
      if (search.visible) search.forceActiveFocus()
      else list.forceActiveFocus()
    }
  }
  function choose(i) { if (i >= 0 && i < list.count) { root.picked(list.model[i].value); popup.close() } }

  Popup {
    id: popup
    focus: true
    y: root.height + 2
    width: Math.max(root.width, 240)
    height: Math.min(320, list.contentHeight + (search.visible ? 44 : 12))
    padding: 6
    background: Rectangle { color: Theme.menuBg; radius: Theme.radiusMd; border.color: Theme.cardBorder }

    Column {
      anchors.fill: parent
      spacing: 6

      Rectangle {
        id: searchBox
        visible: root.items.length > 10
        width: parent.width
        height: visible ? 26 : 0
        radius: Theme.radiusMd
        color: Theme.chipBg
        TextInput {
          id: search
          anchors { fill: parent; leftMargin: 8; rightMargin: 8 }
          verticalAlignment: TextInput.AlignVCenter
          color: Theme.fg
          font.family: Theme.fontFamily
          font.pixelSize: Theme.fontMd
          Keys.onEscapePressed: popup.close()
          Keys.onUpPressed: list.decrementCurrentIndex()
          Keys.onDownPressed: list.incrementCurrentIndex()
          onAccepted: root.choose(Math.max(0, list.currentIndex))
          onTextChanged: list.currentIndex = 0
        }
      }

      ListView {
        id: list
        width: parent.width
        height: parent.height - (searchBox.visible ? 32 : 0)
        clip: true
        highlightMoveDuration: 0
        Keys.onReturnPressed: root.choose(currentIndex)
        Keys.onEnterPressed: root.choose(currentIndex)
        Keys.onSpacePressed: root.choose(currentIndex)
        model: root.items.filter(i => i.label.toLowerCase().includes(search.text.toLowerCase()))
        delegate: Rectangle {
          required property var modelData
          width: ListView.view.width
          height: 26
          radius: Theme.radiusMd
          color: modelData.value === root.current ? Theme.chipBgHover : rowArea.containsMouse ? Theme.chipBg : "transparent"
          border.width: ListView.isCurrentItem ? 1 : 0
          border.color: Theme.accent
          T {
            anchors { left: parent.left; right: parent.right; leftMargin: 8; rightMargin: 8; verticalCenter: parent.verticalCenter }
            text: parent.modelData.label
          }
          // a MouseArea, not a TapHandler: it keeps the click, which would otherwise also open the dropdown under it
          MouseArea {
            id: rowArea
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: { root.picked(parent.modelData.value); popup.close() }
          }
        }
      }
    }
  }
}
