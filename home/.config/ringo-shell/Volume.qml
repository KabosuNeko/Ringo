import Quickshell
import Quickshell.Services.Pipewire
import QtQuick
import QtQuick.Layouts
RowLayout {
  id: root
  signal volumeChanged
  // PipeWire answers after startup: its first volume is not a key press
  property bool settled: false
  onReadyChanged: if (ready) Qt.callLater(() => root.settled = true)
  onVolChanged: if (root.settled) root.volumeChanged()
  onMutedChanged: if (root.settled) root.volumeChanged()
  property string fg: Theme.fg
  property string mutedFg: Theme.deleting
  property var sink: Pipewire.defaultAudioSink
  readonly property bool ready: sink && sink.ready
  readonly property bool muted: ready && sink.audio.muted
  readonly property int vol: ready ? Math.round(sink.audio.volume * 100) : 0

  readonly property bool isHeadphone: root.ready && (root.sink.description || "").toLowerCase().includes("headphone")
  spacing: 4 * Config.paddingScale

  property string icon: {
    if (!ready || muted) return isHeadphone ? "\uf025" : String.fromCodePoint(0xf0581)
    if (isHeadphone) return "\uee58"
    if (vol === 0) return String.fromCodePoint(0xf0581)
    if (vol < 40) return String.fromCodePoint(0xf0580)
    return String.fromCodePoint(0xf057e)
  }

  Text {
    text: root.icon

    color: {
      if (root.muted || vol === 0) {
        return root.mutedFg
      }
      return root.fg
    }

    font.family: Theme.nerdFontFamily
    font.pixelSize: Theme.fontXs * Config.pillScale
  }

  Text {
    text: {
      if (!root.ready) return "-"
      if (root.muted) return "0%"
      return root.vol + "%"
    }
    color: fg

    font {
      pixelSize: Theme.fontXs * Config.pillScale
      family: Theme.fontFamily
      weight: 500
    }
  }

  PwObjectTracker {
    objects: [root.sink]
  }

  WheelHandler {
    orientation: Qt.Vertical
    onWheel: (event) => {
      if (!root.sink || !root.sink.ready) return
      const step = 0.03
      const delta = event.angleDelta.y > 0 ? step : -step
      root.sink.audio.volume = Math.max(0, Math.min(1.0, root.sink.audio.volume + delta))
    }
  }
}
