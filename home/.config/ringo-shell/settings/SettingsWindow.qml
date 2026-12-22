import QtQuick
import QtQuick.Layouts
import Quickshell
import "../nav.js" as Nav
import qs

// A sidebar of named pages, one loaded at a time. A window of its own: niri places and resizes it like any app.
FloatingWindow {
  id: win

  property string pageId: ""
  signal closeRequested
  signal pageRequested(string id)

  readonly property var pages: [
    { id: "network", icon: "󰖩", name: "Network", group: "Connections" },
    { id: "bluetooth", icon: "󰂯", name: "Bluetooth", group: "Connections" },
    { id: "audio", icon: "󰕾", name: "Audio", group: "Devices" },
    { id: "display", icon: "󰍹", name: "Display", group: "Devices" },
    { id: "input", icon: "󰌌", name: "Input", group: "Devices" },
    { id: "power", icon: "󰂄", name: "Power", group: "Devices" },
    { id: "appearance", icon: "󰏘", name: "Appearance", group: "Desktop" },
    { id: "bar", icon: "󰍜", name: "Bar", group: "Desktop" },
    { id: "panels", icon: "󰨇", name: "Panels", group: "Desktop" },
    { id: "windows", icon: "󰕰", name: "Windows", group: "Desktop" },
    { id: "notifications", icon: "󰂚", name: "Notifications", group: "Desktop" },
    { id: "apps", icon: "󰀻", name: "Apps", group: "Apps" },
    { id: "capture", icon: "󰄀", name: "Capture", group: "Apps" },
    { id: "account", icon: "󰀄", name: "Account", group: "System" },
    { id: "updates", icon: "󰚰", name: "Updates", group: "System" },
    { id: "system", icon: "󰌢", name: "System", group: "System" }
  ]
  readonly property var page: pages.find(p => p.id === pageId) ?? pages[0]
  function step(delta: int): void { pageRequested(pages[(pages.indexOf(page) + delta + pages.length) % pages.length].id) }

  title: "Ringo Settings"
  implicitWidth: 920
  implicitHeight: 650
  color: Theme.bg
  // closed by niri as well as by Esc and the close button
  onVisibleChanged: if (!visible) closeRequested()

  Item {
    id: panel
    anchors.fill: parent
    focus: true
    Keys.onPressed: event => event.accepted = Nav.key(event.key, event.modifiers, panel, loader, Window.activeFocusItem, win.step, win.closeRequested)
    // a control reached by the keyboard scrolls into view
    readonly property Item focused: Window.activeFocusItem
    onFocusedChanged: {
      let item = focused
      while (item && item !== loader) item = item.parent
      if (!item) return
      const y = focused.mapToItem(flick.contentItem, 0, 0).y
      if (y < flick.contentY) flick.contentY = Math.max(0, y - 8)
      else if (y + focused.height > flick.contentY + flick.height)
        flick.contentY = Math.min(flick.contentHeight - flick.height, y + focused.height - flick.height + 8)
    }

    RowLayout {
      anchors.fill: parent
      anchors.margins: 12
      spacing: 14

      // more pages than a short window has room for
      Flickable {
        Layout.fillHeight: true
        implicitWidth: rail.implicitWidth + 8
        contentHeight: rail.implicitHeight + 8
        boundsBehavior: Flickable.StopAtBounds
        clip: true
        Rail {
          id: rail
          x: 4 // room for the focus ring
          y: 4
          pages: win.pages
          current: win.page.id
          labels: true
          active: panel.activeFocus
          onPicked: id => { win.pageRequested(id); panel.forceActiveFocus() }
        }
      }

      Rectangle { Layout.fillHeight: true; implicitWidth: 1; color: Theme.cardBorder }

      ColumnLayout {
        Layout.fillWidth: true
        Layout.fillHeight: true
        spacing: 10

        RowLayout {
          Layout.fillWidth: true
          T { text: win.page.name; size: 4; font.bold: true; Layout.fillWidth: true; Layout.leftMargin: 16 }
          IconButton { icon: "󰅖"; size: 24; onClicked: win.closeRequested() }
        }
        T {
          readonly property string error: Config.configError || NiriSettings.error
          visible: error !== ""
          Layout.fillWidth: true
          Layout.leftMargin: 16
          text: error
          color: Theme.deleting
          size: -1
          wrapMode: Text.Wrap
          elide: Text.ElideNone
        }

        Flickable {
          id: flick
          Layout.fillWidth: true
          Layout.fillHeight: true
          clip: true
          contentWidth: width
          contentHeight: Math.max(height, loader.item ? loader.item.implicitHeight : 0)
          boundsBehavior: Flickable.StopAtBounds

          Loader {
            id: loader
            transform: Appear { id: pageIn; target: loader; from: 6; duration: Theme.motionFast }
            onLoaded: pageIn.replay()
            x: 16
            width: flick.width - 32
            height: flick.contentHeight
            source: "Set" + win.page.name + ".qml"
            onSourceChanged: flick.contentY = 0
          }
        }
      }
    }
  }
}
