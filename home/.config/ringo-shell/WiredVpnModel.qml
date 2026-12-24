import QtQuick
import Quickshell
import Quickshell.Io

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
    model.networkError = ""
    networkConnections.running = true
    networkTimeout.restart()
  }

  // `nmcli -t` separates fields with ':' and escapes ':' and '\' inside a
  // field with '\', so a VPN named "work:hn" arrives as "work\:hn".
  function splitTerse(line: string): var {
    const fields = [""]
    for (let i = 0; i < line.length; i++) {
      const c = line[i]
      if (c === "\\" && i + 1 < line.length) fields[fields.length - 1] += line[++i]
      else if (c === ":") fields.push("")
      else fields[fields.length - 1] += c
    }
    return fields
  }

  function parseNetworkConnections(text): void {
    const rows = []
    const lines = text.split("\n")
    for (let i = 0; i < lines.length; i++) {
      const line = lines[i].trim()
      if (line.length === 0) continue
      const parts = model.splitTerse(line)
      if (parts.length < 2) continue
      if (parts[1] !== "vpn" && parts[1] !== "wireguard") continue
      rows.push({
        name: parts[0],
        type: parts[1],
        active: parts.length > 2 && parts[2] !== ""
      })
    }
    model.vpnConnections = rows
    if (model.vpnIndex >= rows.length) model.vpnIndex = 0
  }

  function activeVpn(): var {
    for (let i = 0; i < model.vpnConnections.length; i++)
      if (model.vpnConnections[i].active) return model.vpnConnections[i]
    return null
  }

  function vpnLabel(): string {
    if (model.networkError.length > 0) return "Error"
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
    stdout: StdioCollector { id: networkConnectionsOut; waitForEnd: true }
    stderr: StdioCollector { id: networkConnectionsErr; waitForEnd: true }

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
    stderr: StdioCollector { id: networkActionErr; waitForEnd: true }

    onExited: (code, status) => {
      if (code !== 0)
        model.networkError = networkActionErr.text.trim() || ("nmcli exited with " + code)
      model.refreshNetwork()
    }
  }
}
