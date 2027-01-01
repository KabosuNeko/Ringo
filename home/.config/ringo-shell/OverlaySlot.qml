import QtQuick

// A panel of the island, loaded while it is on screen. `box` and `notificationModule` are shell.qml's, resolved
// through the context chain
Item {
  id: slot

  property bool open: false
  property real openHeight: 0
  property real widthInset: 28
  // the password prompt shows over popups and OSDs; every other panel hides under all three
  property bool onTop: false
  property alias sourceComponent: loader.sourceComponent
  readonly property alias item: loader.item

  // true while the exit fade runs
  readonly property bool closing: !open && opacity > 0
  property real shownHeight: 0
  property real shownWidth: 0

  onOpenChanged: {
    if (!open) return
    captureSize()
    // still fading out: the Loader kept it
    if (item) item.forceActiveFocus()
  }
  onOpenHeightChanged: if (open) captureSize()

  function captureSize(): void {
    shownHeight = openHeight
    shownWidth = box.baseWidth
  }

  anchors.horizontalCenter: parent.horizontalCenter
  anchors.top: parent.top
  anchors.topMargin: 12
  // freeze the size during the exit so anchored children do not collapse
  width: open ? box.baseWidth - widthInset : closing ? shownWidth - widthInset : 0
  height: open ? openHeight : closing ? shownHeight : 0
  opacity: open && (onTop || !notificationModule.active && box.activeOsd === "" && !box.polkitOpen) ? 1 : 0
  visible: opacity > 0
  enabled: open

  Behavior on opacity {
    NumberAnimation { duration: Theme.motionFast; easing.type: Theme.easeOut }
  }

  Loader {
    id: loader
    anchors.fill: parent
    active: slot.open || slot.closing
    onLoaded: item.forceActiveFocus()
  }
}
