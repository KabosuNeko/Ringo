import QtQuick

// Makes its parent pressable by pointer and keyboard: Tab and the arrows reach it, Enter or Space presses it
Item {
  id: root
  signal activated()
  anchors.fill: parent
  activeFocusOnTab: enabled
  Keys.onSpacePressed: root.activated()
  Keys.onReturnPressed: root.activated()
  Keys.onEnterPressed: root.activated()
  TapHandler { onTapped: root.activated() }
  FocusRing {}
}
