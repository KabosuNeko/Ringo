import QtQuick
import QtQuick.Layouts
import Quickshell.Services.Pipewire
import qs

// Output and input devices, and each playing app's volume
ColumnLayout {
  readonly property var sinks: Pipewire.nodes.values.filter(n => n.isSink && !n.isStream && n.audio)
  readonly property var sources: Pipewire.nodes.values.filter(n => !n.isSink && !n.isStream && n.audio)
  readonly property var streams: Pipewire.nodes.values.filter(n => n.isStream && n.isSink && n.audio)
  spacing: 10

  PwObjectTracker { objects: sinks.concat(sources, streams) }

  Section { text: "Output" }
  Setting {
    visible: Pipewire.defaultAudioSink !== null
    label: "Volume"
    RowLayout {
      readonly property bool stretches: true
      spacing: 8
      Range {
        Layout.fillWidth: true
        value: Math.round((Pipewire.defaultAudioSink?.audio?.volume ?? 0) * 100)
        from: 0
        to: Config.s.volumeMax
        suffix: "%"
        onMoved: v => Pipewire.defaultAudioSink.audio.volume = v / 100
      }
      Toggle { checked: !(Pipewire.defaultAudioSink?.audio?.muted ?? true); onToggled: on => Pipewire.defaultAudioSink.audio.muted = !on }
    }
  }
  Repeater {
    model: sinks
    DeviceRow {
      required property var modelData
      node: modelData
      current: modelData === Pipewire.defaultAudioSink
      onPicked: Pipewire.preferredDefaultAudioSink = modelData
    }
  }
  Setting {
    label: "Loudest"
    hint: "How far the volume keys and the sliders go; past 100% amplifies and can distort"
    Select {
      options: [{ value: 100, label: "100%" }, { value: 150, label: "150%" }]
      current: Config.s.volumeMax
      onPicked: v => Config.set("volumeMax", v)
    }
  }

  Section { text: "Input"; visible: sources.length > 0 }
  Setting {
    visible: Pipewire.defaultAudioSource !== null
    label: "Volume"
    RowLayout {
      readonly property bool stretches: true
      spacing: 8
      Range {
        Layout.fillWidth: true
        value: Math.round((Pipewire.defaultAudioSource?.audio?.volume ?? 0) * 100)
        from: 0
        to: 100
        suffix: "%"
        onMoved: v => Pipewire.defaultAudioSource.audio.volume = v / 100
      }
      Toggle { checked: !(Pipewire.defaultAudioSource?.audio?.muted ?? true); onToggled: on => Pipewire.defaultAudioSource.audio.muted = !on }
    }
  }
  Repeater {
    model: sources
    DeviceRow {
      required property var modelData
      node: modelData
      current: modelData === Pipewire.defaultAudioSource
      onPicked: Pipewire.preferredDefaultAudioSource = modelData
    }
  }

  Section { text: "Applications" }
  T { visible: streams.length === 0; text: "Nothing is playing"; color: Theme.fg4 }
  Repeater {
    model: streams
    Setting {
      id: row
      required property var modelData
      label: modelData.properties["application.name"] ?? modelData.name
      hint: modelData.properties["media.name"] ?? ""
      Range {
        value: Math.round((row.modelData.audio?.volume ?? 0) * 100)
        from: 0
        to: Config.s.volumeMax
        suffix: "%"
        onMoved: v => row.modelData.audio.volume = v / 100
      }
    }
  }
  Item { Layout.fillHeight: true }
}
