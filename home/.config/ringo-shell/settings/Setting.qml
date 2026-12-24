import QtQuick
import QtQuick.Layouts
import qs

// One settings row: a label (and a dim hint under it) on the left, the control on the right.
// A band under the pointer leads the eye from a label to its control across a wide page
Item {
  id: root

  property string label
  property string hint
  default property alias control: slot.data

  Layout.fillWidth: true
  implicitWidth: row.implicitWidth
  implicitHeight: row.implicitHeight + 12

  HoverHandler { id: hover }
  Rectangle {
    anchors { fill: parent; leftMargin: -8; rightMargin: -8 }
    radius: Theme.radiusMd
    color: hover.hovered ? Theme.chipBg : "transparent"
  }

  RowLayout {
    id: row
    anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter }
    spacing: 12

    ColumnLayout {
      Layout.fillWidth: true
      spacing: 1
      T { Layout.fillWidth: true; text: root.label }
      T { Layout.fillWidth: true; visible: root.hint !== ""; text: root.hint; color: Theme.fg4; size: -2; wrapMode: Text.Wrap; elide: Text.ElideNone }
    }

    // a dropdown, slider or text box grows with the page (40%), so a wide window spreads its controls out
    Item {
      id: slot
      readonly property bool wide: children.some(c => c.stretches === true)
      implicitWidth: wide ? Math.max(220, Math.min(520, Math.round((root.parent?.width ?? 0) * 0.4))) : Math.max(childrenRect.width, 1)
      implicitHeight: Math.max(childrenRect.height, 24)
    }
  }
  Component.onCompleted: {
    for (const c of slot.children)
      if (c.stretches === true) c.width = Qt.binding(() => slot.width)
  }
}
