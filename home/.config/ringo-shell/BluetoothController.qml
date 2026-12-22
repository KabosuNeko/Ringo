pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Bluetooth
import IslandBackend

// Bluetooth through BlueZ. No pairing agent is registered, so a device that asks
// for a PIN or passkey has to be paired once with bluetoothctl.
Singleton {
  id: root

  readonly property BluetoothAdapter adapter: Bluetooth.defaultAdapter
  readonly property bool enabled: adapter?.enabled ?? false
  readonly property bool scanning: adapter?.discovering ?? false
  readonly property string adapterName: adapter?.name ?? ""

  // A scan reports every BLE advertiser in range; list only devices with a real
  // name (deviceName, not the alias that repeats the address) or that are ours.
  readonly property var devices: enabled
    ? adapter.devices.values.filter(d => d.deviceName !== "" || d.paired || d.connected) : []
  readonly property string currentDeviceName: devices.find(d => d.connected)?.name ?? ""

  // the device being paired or connected
  property BluetoothDevice pending: null
  property bool pairing: false
  readonly property bool busy: pending !== null

  property string error: ""
  readonly property string errorMessage: error !== "" ? error : adapter ? "" : "No Bluetooth adapter found"
  readonly property string statusText: scanning ? "Scanning..." : busy ? "Working..." : ""

  function setEnabled(on: bool): void {
    if (!adapter) return
    error = ""
    if (adapter.enabled === on) {
      StateStore.set("bluetooth.enabled", on)
      return
    }
    if (on && adapter.state === BluetoothAdapterState.Blocked) {
      error = "Bluetooth is blocked by a hardware switch or rfkill."
      return
    }
    radioCheck.wanted = on
    radioCheck.restart()
    adapter.enabled = on
  }

  // Bounded: a forgotten scan must not keep the radio busy.
  function scan(): void {
    if (!enabled) return
    adapter.discovering = true
    scanLimit.restart()
  }

  function stopScan(): void {
    scanLimit.stop()
    if (scanning) adapter.discovering = false
  }

  function pair(device: BluetoothDevice): void {
    error = ""
    pairing = true
    pending = device
    device.pair()
  }

  function connectTo(device: BluetoothDevice): void {
    error = ""
    pairing = false
    pending = device
    device.connect()
  }

  function forget(device: BluetoothDevice): void {
    error = ""
    device.forget()
  }

  // Applied once, when the adapter shows up: from then on the user's toggle wins.
  property bool restored: false
  function restore(): void {
    if (restored || !adapter) return
    restored = true
    const saved = StateStore.get("bluetooth.enabled", null)
    if (typeof saved === "boolean" && saved !== adapter.enabled) setEnabled(saved)
  }
  onAdapterChanged: restore()
  Component.onCompleted: restore()

  Connections {
    target: root.adapter
    function onEnabledChanged(): void {
      if (!radioCheck.running || root.adapter.enabled !== radioCheck.wanted) return
      radioCheck.stop()
      StateStore.set("bluetooth.enabled", radioCheck.wanted)
    }
  }

  // Quickshell only logs BlueZ's errors; how the attempt ended has to be read
  // from the device.
  Connections {
    target: root.pending
    function onPairingChanged(): void {
      const device = root.pending
      if (!root.pairing || device.pairing) return
      root.pending = null
      if (device.paired) device.trusted = true // future connects need no re-authorization
      else root.error = `Pairing with ${device.name} failed. If it needs a PIN or passkey, pair it once with bluetoothctl.`
    }
    function onStateChanged(): void {
      const device = root.pending
      if (root.pairing) return
      if (device.state === BluetoothDeviceState.Disconnected) root.error = `Connecting to ${device.name} failed.`
      else if (device.state !== BluetoothDeviceState.Connected) return
      root.pending = null
    }
  }

  Timer {
    id: radioCheck
    property bool wanted: false
    interval: 3000
    onTriggered: root.error = "Unable to turn Bluetooth " + (wanted ? "on." : "off.")
  }

  Timer { id: scanLimit; interval: 10000; onTriggered: root.stopScan() }

  // busy blocks the page, so an attempt that never reports back must still end
  Timer {
    interval: 60000
    running: root.busy
    onTriggered: {
      root.error = `${root.pending.name} did not answer.`
      if (root.pairing) root.pending.cancelPair()
      root.pending = null
    }
  }
}
