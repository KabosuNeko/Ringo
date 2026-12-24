import QtQuick
import QtQuick.Layouts
import Quickshell.Bluetooth
import qs

// The adapter, paired devices (connect, trust, forget) and pairing new ones
ColumnLayout {
  id: page
  readonly property var adapter: Bluetooth.defaultAdapter
  readonly property var devices: adapter ? adapter.devices.values : []
  readonly property var paired: devices.filter(d => d.paired || d.bonded).sort((a, b) => (b.connected - a.connected) || a.name.localeCompare(b.name))
  readonly property var others: devices.filter(d => !d.paired && !d.bonded)
  spacing: 10

  Component.onDestruction: if (adapter?.discovering) adapter.discovering = false

  T { visible: page.adapter === null; text: "No Bluetooth adapter"; color: Theme.fg4 }

  Section { visible: page.adapter !== null; text: "Adapter"; Layout.topMargin: 0 }
  Setting {
    visible: page.adapter !== null
    label: "Bluetooth"
    hint: BluetoothController.error || (page.adapter?.name ?? "")
    Toggle { checked: page.adapter?.enabled ?? false; onToggled: c => BluetoothController.setEnabled(c) }
  }
  Setting {
    visible: page.adapter?.enabled ?? false
    label: "Visible to other devices"
    hint: "Lets a phone or another computer find this one to pair"
    Toggle { checked: page.adapter?.discoverable ?? false; onToggled: c => page.adapter.discoverable = c }
  }

  Section { visible: page.adapter?.enabled ?? false; text: "Paired devices" }
  T { visible: (page.adapter?.enabled ?? false) && page.paired.length === 0; text: "None"; color: Theme.fg4 }
  Repeater {
    model: (page.adapter?.enabled ?? false) ? page.paired : []
    Setting {
      id: row
      required property var modelData
      label: modelData.name || modelData.address
      hint: [modelData.connected ? "Connected" : "Not connected", modelData.batteryAvailable ? "battery " + Math.round(modelData.battery * 100) + "%" : "",
        modelData.address].filter(x => x !== "").join("  ·  ")
      RowLayout {
        spacing: 8
        T { text: "Trusted"; color: Theme.fg4; size: -1 }
        // trusted devices connect on their own, without asking
        Toggle { checked: row.modelData.trusted; onToggled: c => row.modelData.trusted = c }
        Button {
          text: row.modelData.connected ? "Disconnect" : BluetoothController.pending === row.modelData ? "Connecting…" : "Connect"
          enabled: !BluetoothController.busy
          onClicked: row.modelData.connected ? row.modelData.disconnect() : BluetoothController.connectTo(row.modelData)
        }
        // two presses: a forgotten device has to be paired again
        ConfirmButton { label: "Forget"; onConfirmed: BluetoothController.forget(row.modelData) }
      }
    }
  }

  RowLayout {
    visible: page.adapter?.enabled ?? false
    Layout.fillWidth: true
    Layout.topMargin: 6
    Section { text: "Other devices"; Layout.fillWidth: true }
    Button { text: page.adapter?.discovering ? "Stop scanning" : "Scan"; onClicked: page.adapter.discovering = !page.adapter.discovering }
  }
  T {
    visible: (page.adapter?.enabled ?? false) && page.others.length === 0
    text: page.adapter?.discovering ? "Looking…" : "Scan to find devices nearby"
    color: Theme.fg4
  }
  Repeater {
    model: (page.adapter?.enabled ?? false) ? page.others : []
    Setting {
      id: other
      required property var modelData
      label: modelData.name || modelData.address
      hint: modelData.pairing ? "Pairing…" : modelData.address
      Button {
        text: other.modelData.pairing ? "Cancel" : "Pair"
        enabled: other.modelData.pairing || !BluetoothController.busy
        onClicked: other.modelData.pairing ? BluetoothController.cancelPair(other.modelData) : BluetoothController.pair(other.modelData)
      }
    }
  }
  Item { Layout.fillHeight: true }
}
