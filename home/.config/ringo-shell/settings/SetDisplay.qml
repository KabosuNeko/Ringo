import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import "../niri.js" as Niri
import qs

// Applying shows the layout at once and asks to keep it; without an answer the old one is back after 15 s.
ColumnLayout {
  id: page
  property var outputs: [] // as niri has them
  property var edits: ({}) // name -> as chosen
  property var kept: []    // what Apply showed
  property int countdown: 0
  property string error: ""
  spacing: 10

  // the page left before Keep: nothing would count down any more
  Component.onDestruction: if (countdown > 0) show(outputs, true)

  function edit(name: string, key: string, value: var): void {
    edits = Object.assign({}, edits, { [name]: Object.assign({}, edits[name], { [key]: value }) })
  }
  function show(states: var, detached: bool): void {
    const calls = states.reduce((all, o) => all.concat(Niri.outputCommands(o)), [])
    // one argument list, calls parted by ";"
    const command = ["sh", "-c", `run() { niri msg output "$@" || failed=1; }
      failed=; n=$#; while [ "$n" -gt 0 ]; do
        call=$1; shift; n=$((n - 1)); eval "run $call"
      done; [ -z "$failed" ]`, "sh"].concat(calls.map(c => c.map(a => "'" + a.replace(/'/g, "'\\''") + "'").join(" ")))
    if (detached) { Quickshell.execDetached(command); return }
    setter.exec(command)
  }
  function apply(): void {
    kept = outputs.map(o => edits[o.name])
    show(kept, false)
    countdown = 15
  }
  function keep(): void {
    countdown = 0
    NiriSettings.setOutputs(Object.assign({}, NiriSettings.outputs, kept.reduce((all, o) => (all[o.name] = o, all), {})))
    reread.restart()
  }
  function revert(): void {
    countdown = 0
    show(outputs, false)
    reread.restart()
  }

  Process {
    id: setter
    stderr: StdioCollector { id: setterError }
    onExited: code => page.error = code === 0 ? "" : setterError.text.trim()
  }
  Process {
    id: query
    running: true
    command: ["niri", "msg", "--json", "outputs"]
    stdout: StdioCollector {
      onStreamFinished: {
        if (text.trim() === "") return
        page.outputs = Niri.outputs(text)
        page.edits = page.outputs.reduce((all, o) => (all[o.name] = o, all), {})
      }
    }
  }
  Timer { id: reread; interval: 1000; onTriggered: query.running = true }
  Timer {
    running: page.countdown > 0
    interval: 1000
    repeat: true
    onTriggered: if (--page.countdown === 0) page.revert()
  }

  T { Layout.fillWidth: true; visible: page.error !== ""; text: page.error; color: Theme.deleting; size: -1; wrapMode: Text.Wrap; elide: Text.ElideNone }

  Repeater {
    model: page.outputs
    ColumnLayout {
      id: card
      required property var modelData
      required property int index
      readonly property var e: page.edits[modelData.name] ?? modelData
      function set(key: string, value: var): void { page.edit(modelData.name, key, value) }
      Layout.fillWidth: true
      spacing: 8

      Section { text: "󰍹  " + card.modelData.name; Layout.topMargin: card.index === 0 ? 0 : 16 }
      T { visible: text !== ""; text: card.modelData.label; color: Theme.fg4; size: -2 }
      Setting {
        label: "Enabled"
        // the last screen on stays on
        Toggle { checked: card.e.on; onToggled: on => { if (on || page.outputs.some(o => o.name !== card.modelData.name && page.edits[o.name].on)) card.set("on", on) } }
      }
      ColumnLayout {
        visible: card.e.on
        Layout.fillWidth: true
        spacing: 8
        Setting {
          label: "Mode"
          Select {
            options: card.modelData.modes.map(m => ({ value: m, label: m.replace("@", "  ").replace(/\.?0*$/, "") + " Hz" }))
            current: card.e.mode
            onPicked: v => card.set("mode", v)
          }
        }
        Setting {
          label: "Scale"
          Range { value: card.e.scale; from: 0.5; to: 3; step: 0.25; decimals: 2; suffix: "x"; onMoved: v => card.set("scale", v) }
        }
        Setting {
          label: "Rotation"
          hint: "Counter-clockwise"
          Select { options: ["normal", "90", "180", "270", "flipped", "flipped-90", "flipped-180", "flipped-270"]; current: card.e.transform; onPicked: v => card.set("transform", v) }
        }
        Setting {
          visible: page.outputs.length > 1
          label: "Position"
          hint: card.e.x + ", " + card.e.y
          RowLayout {
            id: placing
            property string side: "right"
            spacing: 6
            Select {
              implicitWidth: 120
              options: [{ value: "left", label: "Left of" }, { value: "right", label: "Right of" }, { value: "above", label: "Above" }, { value: "below", label: "Below" }]
              current: placing.side
              onPicked: v => placing.side = v
            }
            Select {
              implicitWidth: 130
              options: page.outputs.filter(o => o.name !== card.modelData.name).map(o => o.name)
              placeholder: "Screen"
              onPicked: v => page.edits = Object.assign({}, page.edits, { [card.modelData.name]: Niri.place(card.e, page.edits[v], placing.side) })
            }
          }
        }
        Setting {
          visible: card.modelData.vrrSupported
          label: "Variable refresh rate"
          Toggle { checked: card.e.vrr; onToggled: on => card.set("vrr", on) }
        }
      }
    }
  }

  Rectangle {
    visible: page.countdown > 0
    Layout.fillWidth: true
    implicitHeight: 42
    radius: Theme.radiusMd
    color: Theme.accentSoft
    RowLayout {
      anchors { fill: parent; margins: 8 }
      T { Layout.fillWidth: true; text: "Keep this layout? Back to the old one in " + page.countdown + " s" }
      Button { text: "Revert"; onClicked: page.revert() }
      Button { text: "Keep"; accent: true; onClicked: page.keep() }
    }
  }
  RowLayout {
    Layout.topMargin: 6
    spacing: 8
    Button { text: "Apply"; accent: true; enabled: page.countdown === 0 && page.outputs.length > 0; onClicked: page.apply() }
    Button { text: "Reload"; enabled: page.countdown === 0; onClicked: query.running = true }
    Button {
      text: "Forget saved layout"
      enabled: Object.keys(NiriSettings.outputs).length > 0
      onClicked: { NiriSettings.setOutputs({}); reread.restart() }
    }
  }

  Section { text: "Brightness"; visible: BrightnessController.maximum > 0 }
  Setting {
    visible: BrightnessController.maximum > 0
    label: "Built-in screen"
    hint: BrightnessController.error
    // from 1: a black screen hides the slider that would bring it back
    Range { value: Math.round(BrightnessController.percent * 100); from: 1; to: 100; suffix: "%"; onMoved: v => BrightnessController.setPercent(v / 100) }
  }

  Section { text: "Night light" }
  Setting {
    label: "Night light"
    hint: NightLightController.error || (NightLightController.active ? NightLightController.temperature + " K now" : "")
    Toggle { checked: NightLightController.enabled; onToggled: on => NightLightController.enabled = on }
  }
  Setting {
    label: "Hold"
    hint: "Keeps one colour whatever the time"
    Select {
      options: [{ value: "off", label: "Follow the schedule" }, { value: "low", label: "Night colour" }, { value: "high", label: "Day colour" }]
      current: NightLightController.force
      onPicked: v => NightLightController.setForce(v)
    }
  }
  Setting {
    label: "Night colour"
    Range { value: Config.s.nightLightLowTemperature; from: 2500; to: 5000; step: 100; suffix: " K"; onMoved: v => Config.setNightLight(v, Config.s.nightLightHighTemperature, Config.s.nightLightGamma) }
  }
  Setting {
    label: "Day colour"
    Range { value: Config.s.nightLightHighTemperature; from: 5000; to: 7000; step: 100; suffix: " K"; onMoved: v => Config.setNightLight(Config.s.nightLightLowTemperature, v, Config.s.nightLightGamma) }
  }
  Setting {
    label: "Intensity"
    Range { value: Config.s.nightLightGamma; from: 0.8; to: 1.2; step: 0.05; decimals: 2; onMoved: v => Config.setNightLight(Config.s.nightLightLowTemperature, Config.s.nightLightHighTemperature, v) }
  }
  Setting {
    label: "When"
    hint: Config.s.nightSchedule === "sun" ? "At the weather's place, in Bar" : ""
    Select {
      options: [{ value: "sun", label: "Sunset to sunrise" }, { value: "hours", label: "Set hours" }]
      current: Config.s.nightSchedule
      onPicked: v => Config.set("nightSchedule", v)
    }
  }
  Setting {
    visible: Config.s.nightSchedule === "hours"
    label: "From and to"
    hint: "24-hour HH:MM, applied on Enter"
    RowLayout {
      id: hours
      readonly property var time: /^([01]\d|2[0-3]):[0-5]\d$/
      spacing: 8
      Field { implicitWidth: 80; text: Config.s.nightStart; onAccepted: t => { if (hours.time.test(t.trim())) Config.set("nightStart", t.trim()) } }
      T { text: "to"; color: Theme.fg4 }
      Field { implicitWidth: 80; text: Config.s.nightEnd; onAccepted: t => { if (hours.time.test(t.trim())) Config.set("nightEnd", t.trim()) } }
    }
  }
  Item { Layout.fillHeight: true }
}
