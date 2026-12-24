pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// The backlight, through brightnessctl.
Singleton {
  id: root

  property string device: ""
  property int maximum: 0
  property int brightness: 0
  readonly property real percent: maximum > 0 ? brightness / maximum : 0
  readonly property string icon: {
    if (percent >= 0.75) return String.fromCodePoint(0xf00e0)
    if (percent >= 0.50) return String.fromCodePoint(0xf00df)
    if (percent >= 0.25) return String.fromCodePoint(0xf00de)
    return String.fromCodePoint(0xf00dd)
  }
  property int saved: 0 // before dim()
  property string error: ""

  // brightness moved, by us or by anything else; the first read is not a move
  signal adjusted

  function setPercent(percent: real): void {
    set(Math.max(0.01, Math.min(1, percent)) * maximum)
  }

  // The curve of `brightnessctl -e4`: equal steps look equal.
  function step(delta: real): void {
    if (maximum === 0) return
    const seen = Math.pow(brightness / maximum, 1 / 4) * 100 + delta
    set(Math.pow(Math.max(0, Math.min(100, seen)) / 100, 4) * maximum)
  }

  function dim(): void {
    saved = brightness
    set(Math.min(brightness, 0.10 * maximum)) // it may be darker already
  }

  function restore(): void {
    if (saved > 0) set(saved)
    saved = 0
  }

  function set(value: real): void {
    if (maximum === 0) return
    const raw = Math.max(1, Math.min(maximum, Math.round(value)))
    if (raw === brightness) return
    brightness = raw
    adjusted()
    if (!writer.running) writer.write()
  }

  function read(): void {
    if (maximum === 0 || writer.running) return // our own write is still on its way
    file.reload()
    const raw = parseInt(file.text())
    if (isNaN(raw) || raw === brightness) return
    const first = brightness === 0
    brightness = raw
    if (!first) adjusted()
  }

  Connections {
    target: LockController
    function onResumed(): void { root.read() }
  }

  Process {
    running: true
    // "raw" drives the panel itself; firmware interfaces may do nothing
    command: ["sh", "-c", `cd /sys/class/backlight 2>/dev/null || exit 0
      device=$(grep -lx raw */type 2>/dev/null | head -n 1)
      [ -n "$device" ] || device=$(ls -d */type 2>/dev/null | head -n 1)
      [ -n "$device" ] && echo "\${device%/type} $(cat "\${device%/type}/max_brightness")"`]
    stdout: StdioCollector {
      onStreamFinished: {
        const [device, maximum] = text.trim().split(" ")
        root.device = device
        root.maximum = parseInt(maximum) || 0
        root.read()
      }
    }
  }

  Process {
    id: writer
    property int value: 0
    // a drag moves faster than brightnessctl: only the latest value is written next
    function write(): void {
      value = root.brightness
      running = true
    }
    command: ["setpriv", "--pdeathsig", "TERM", "brightnessctl", "-q", "-c", "backlight", "-d", root.device, "set", value]
    stderr: StdioCollector { id: writeError }
    onExited: code => {
      root.error = code === 0 ? "" : code === 127 ? "brightnessctl is not installed (pacman -S brightnessctl)"
        : writeError.text.trim() || "brightnessctl exited with code " + code
      if (code === 0 && value !== root.brightness) Qt.callLater(write)
      else Qt.callLater(root.read)
    }
  }

  FileView {
    id: file
    path: root.device === "" ? "" : `/sys/class/backlight/${root.device}/brightness`
    blockAllReads: true
    watchChanges: true
    onFileChanged: root.read()
  }
}
