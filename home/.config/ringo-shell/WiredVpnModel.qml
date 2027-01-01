import QtQuick
import Quickshell
import Quickshell.Io
import "nmcli.js" as Nm

// The VPN row of the Network page, from nmcli.
Scope {
  id: model

  property var vpnConnections: []
  property int vpnIndex: 0
  property bool networkBusy: false
  property string networkError: ""

  function refreshNetwork(): void {
    if (model.networkBusy) return
    model.networkBusy = true
    networkConnections.running = true
    networkTimeout.restart()
  }

  function parseNetworkConnections(text): void {
    model.vpnConnections = text.split("\n").map(line => Nm.nmFields(line.trim()))
      .filter(f => f[1] === "vpn" || f[1] === "wireguard")
      .map(f => ({ name: f[0], type: f[1], active: (f[2] ?? "") !== "" }))
    if (model.vpnIndex >= model.vpnConnections.length) model.vpnIndex = 0
  }

  function activeVpn(): var { return model.vpnConnections.find(c => c.active) ?? null }

  function vpnLabel(): string {
    if (model.networkError.length > 0) return model.networkError
    const active = model.activeVpn()
    if (active) return active.name
    if (model.vpnConnections.length === 0) return "None"
    const vpn = model.vpnConnections[model.vpnIndex]
    return vpn ? vpn.name + " · off" : "Off"
  }

  function toggleVpn(): void {
    const active = model.activeVpn()
    if (active) {
      model.runNetworkAction(["nmcli", "connection", "down", active.name])
      return
    }
    const vpn = model.vpnConnections[model.vpnIndex]
    if (vpn) model.runNetworkAction(["nmcli", "connection", "up", vpn.name])
  }

  function cycleVpn(): void {
    if (model.vpnConnections.length < 2 || model.activeVpn() !== null) return
    model.networkError = "" // it was about the one before
    model.vpnIndex = (model.vpnIndex + 1) % model.vpnConnections.length
  }

  function runNetworkAction(argv): void {
    model.networkError = ""
    networkAction.command = argv
    networkAction.running = true
  }

  Timer {
    id: networkTimeout
    interval: 5000
    onTriggered: {
      networkConnections.running = false
      model.networkBusy = false
      model.networkError = "NetworkManager did not respond"
    }
  }

  Process {
    id: networkConnections
    command: ["nmcli", "-t", "-f", "NAME,TYPE,DEVICE", "connection", "show"]
    environment: ({ LC_ALL: "C" })
    stdout: StdioCollector { id: networkConnectionsOut }
    stderr: StdioCollector { id: networkConnectionsErr }

    onExited: (code, status) => {
      networkTimeout.stop()
      if (code !== 0)
        model.networkError = networkConnectionsErr.text.trim() || ("nmcli exited with " + code)
      else
        model.parseNetworkConnections(networkConnectionsOut.text)
      model.networkBusy = false
    }
  }

  Process {
    id: networkAction
    environment: ({ LC_ALL: "C" })
    stderr: StdioCollector { id: networkActionErr }

    onExited: (code, status) => {
      if (code !== 0)
        model.networkError = networkActionErr.text.trim() || ("nmcli exited with " + code)
      model.refreshNetwork()
    }
  }
}
