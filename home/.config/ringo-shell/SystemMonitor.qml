pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "system.js" as System

// Numbers for the mini dashboard, sampled only while it is open.
Singleton {
  id: root

  property bool telemetryActive: false

  property string rxRate: "0 B/s"
  property string txRate: "0 B/s"
  property int cpuPercent: 0
  property int ramPercent: 0
  property int diskPercent: 0 // of /
  property int cpuTemp: 0 // degrees C, 0 without a sensor
  property string uptime: "..."
  property string ip: "..."
  property string iface: "..."
  property bool vpn: false

  readonly property string username: Quickshell.env("USER") || Quickshell.env("LOGNAME") || ""
  readonly property string hostname: hostFile.text().trim()

  // the previous sample, and the interfaces with hardware behind them: a VPN or
  // bridge carries traffic that also crosses the real card
  property var traffic: null
  property var cpu: null
  property var hardware: []

  onTelemetryActiveChanged: if (!telemetryActive) {
    traffic = null
    cpu = null
    hardware = []
    rxRate = txRate = "0 B/s"
  }

  function read(file: FileView): string {
    file.reload()
    return file.text()
  }

  Timer {
    interval: 1000
    repeat: true
    triggeredOnStart: true
    running: root.telemetryActive
    onTriggered: {
      root.ramPercent = System.ramPercent(root.read(meminfo))

      const cpu = System.cpu(root.read(stat))
      if (root.cpu) root.cpuPercent = System.cpuPercent(root.cpu, cpu)
      root.cpu = cpu

      if (sensor.path.toString() !== "") root.cpuTemp = Math.round(Number(root.read(sensor)) / 1000)

      if (root.hardware.length === 0) return
      const traffic = System.traffic(root.read(netDev), root.hardware)
      if (root.traffic) {
        root.rxRate = System.rate(Math.max(0, traffic.rx - root.traffic.rx))
        root.txRate = System.rate(Math.max(0, traffic.tx - root.traffic.tx))
      }
      root.traffic = traffic
    }
  }

  Timer {
    interval: 30000
    repeat: true
    triggeredOnStart: true
    running: root.telemetryActive
    onTriggered: {
      root.uptime = System.uptime(parseFloat(root.read(uptimeFile)))
      links.running = true
      disk.running = true
    }
  }

  Process {
    id: links
    command: ["sh", "-c", "ip -j addr; ls -d /sys/class/net/*/device"]
    stdout: StdioCollector { id: linksOut }
    onExited: {
      if (!root.telemetryActive) return
      const lines = linksOut.text.split("\n")
      let addresses = []
      try { addresses = JSON.parse(lines[0]) } catch (e) { console.warn("ip -j addr:", e) }
      root.hardware = lines.slice(1).filter(l => l !== "").map(l => l.split("/")[4])
      const net = System.network(root.read(route), addresses)
      root.ip = net.ip
      root.iface = net.iface
      root.vpn = net.vpn
    }
  }

  Process {
    id: disk
    command: ["df", "--output=pcent", "/"]
    stdout: StdioCollector { onStreamFinished: root.diskPercent = parseInt(text.split("\n")[1]) || 0 }
  }

  // hwmon numbers change between boots: the driver's name says which one is the CPU (Intel, AMD)
  Process {
    running: true
    command: ["sh", "-c", 'grep -lxE "coretemp|k10temp|zenpower" /sys/class/hwmon/hwmon*/name']
    stdout: StdioCollector {
      onStreamFinished: {
        const name = text.split("\n")[0]
        if (name) sensor.path = name.replace(/name$/, "temp1_input")
      }
    }
  }

  FileView { id: sensor; preload: false; blockAllReads: true }
  FileView { id: meminfo; path: "/proc/meminfo"; preload: false; blockAllReads: true }
  FileView { id: stat; path: "/proc/stat"; preload: false; blockAllReads: true }
  FileView { id: netDev; path: "/proc/net/dev"; preload: false; blockAllReads: true }
  FileView { id: route; path: "/proc/net/route"; preload: false; blockAllReads: true }
  FileView { id: uptimeFile; path: "/proc/uptime"; preload: false; blockAllReads: true }
  FileView { id: hostFile; path: "/proc/sys/kernel/hostname"; blockLoading: true }
}
