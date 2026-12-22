pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Networking

// Wi-Fi through NetworkManager: what the radio is doing, in the words the UI shows.
Singleton {
  id: root

  readonly property bool supported: Networking.backend === NetworkBackendType.NetworkManager
  readonly property WifiDevice device: Networking.devices.values.find(d => d.type === DeviceType.Wifi) ?? null
  readonly property bool enabled: Networking.wifiEnabled

  // connected first, then by signal
  readonly property var networks: enabled && device
    ? [...device.networks.values].sort((a, b) => b.connected - a.connected
        || b.signalStrength - a.signalStrength || a.name.localeCompare(b.name))
    : []
  readonly property string currentSsid: networks.find(n => n.connected)?.name ?? ""

  // the network being joined, and whether this attempt created its profile
  property WifiNetwork pending: null
  property bool pendingIsNew: false
  readonly property bool busy: pending !== null
  readonly property bool scanning: scanLabel.running && (device?.scannerEnabled ?? false)

  property string errorMessage: ""
  readonly property string statusText: !supported ? "Unavailable"
    : !device ? "No device"
    : !enabled ? "Off"
    : currentSsid !== "" ? currentSsid
    : scanning ? "Scanning"
    : busy ? "Working..."
    : "On"

  function clearMessages(): void { errorMessage = "" }

  function ready(): bool {
    clearMessages()
    if (!supported) errorMessage = "NetworkManager is not running."
    else if (!device) errorMessage = "No Wi-Fi device is available."
    return errorMessage === ""
  }

  function setEnabled(on: bool): void {
    if (!ready()) return
    if (on && !Networking.wifiHardwareEnabled) {
      errorMessage = "Wi-Fi is blocked by a hardware switch or rfkill."
      return
    }
    Networking.wifiEnabled = on
    radioCheck.wanted = on
    radioCheck.restart()
  }

  // NetworkManager only reports networks in range while the scanner is on, so it
  // stays on until the page that asked for it calls stopScan().
  function scan(): void {
    if (!enabled || !ready()) return
    device.scannerEnabled = true
    scanLabel.restart()
  }

  function stopScan(): void {
    if (device) device.scannerEnabled = false
  }

  function needsPassword(network: WifiNetwork): bool {
    return !network.known && [WifiSecurityType.Sae, WifiSecurityType.Wpa2Psk, WifiSecurityType.WpaPsk].includes(network.security)
  }

  function connectTo(network: WifiNetwork, password: string): void {
    if (busy || !ready()) return
    if (!network) {
      errorMessage = "Selected network is no longer available."
      return
    }
    if (network.connected) return
    const open = network.security === WifiSecurityType.Open || network.security === WifiSecurityType.Owe
    const wantsPassword = needsPassword(network)
    // checked before NetworkManager stores a profile that can never connect
    if (!network.known && !open && !wantsPassword) {
      errorMessage = `${WifiSecurityType.toString(network.security)} networks are not supported here; use nmcli.`
      return
    }
    if (wantsPassword && password.trim() === "") {
      errorMessage = "Enter a password first."
      return
    }
    pendingIsNew = !network.known
    pending = network
    attemptTimeout.restart()
    if (wantsPassword) network.connectWithPsk(password)
    else network.connect()
  }

  function disconnectCurrent(): void {
    if (ready()) networks.find(n => n.connected)?.disconnect()
  }

  function forget(network: WifiNetwork): void {
    clearMessages()
    network.forget()
  }

  function fail(message: string): void {
    const network = pending
    errorMessage = message
    // a kept profile would replay the wrong password instead of asking again
    if (pendingIsNew) network?.forget()
    pending = null
  }

  Connections {
    target: root.pending
    function onConnectedChanged(): void {
      if (root.pending.connected) root.pending = null
    }
    function onConnectionFailed(reason: int): void {
      const name = root.pending.name
      root.fail(reason === ConnectionFailReason.NoSecrets || reason === ConnectionFailReason.WifiAuthTimeout
        ? `Could not join ${name}: wrong password?`
        : reason === ConnectionFailReason.WifiNetworkLost ? `${name} is out of range.`
        : `Could not connect to ${name} (${ConnectionFailReason.toString(reason)}).`)
    }
  }

  // Quickshell only logs a refused write; the property not following is the error.
  Timer {
    id: radioCheck
    property bool wanted: false
    interval: 3000
    onTriggered: if (Networking.wifiEnabled !== wanted) root.errorMessage = "Unable to update Wi-Fi state."
  }

  Timer { id: scanLabel; interval: 5000 }

  // busy blocks the page, so an attempt that never reports back must still end
  Timer {
    id: attemptTimeout
    interval: 60000
    running: root.busy
    onTriggered: root.fail(`Connecting to ${root.pending?.name ?? "the network"} timed out.`)
  }
}
