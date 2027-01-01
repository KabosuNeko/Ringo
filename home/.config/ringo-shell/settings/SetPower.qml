import QtQuick
import QtQuick.Layouts
import Quickshell.Io
import Quickshell.Services.UPower
import qs

ColumnLayout {
  id: page
  readonly property var s: Config.s
  // systemd-logind's HandleLidSwitch, HandleLidSwitchExternalPower ("" follows the first) and HandlePowerKey
  property var logind: ["", "", ""]
  readonly property var actions: [{ value: "suspend", label: "Suspend" }, { value: "lock", label: "Lock" },
    { value: "poweroff", label: "Shut down" }, { value: "ignore", label: "Nothing" }]
  // a drop-in for all three, written as root through polkit, then logind rereads its config
  function setLogind(i, v) {
    const l = logind.slice()
    // not read yet: writing would blank the other two
    if (!l[0] || !l[2]) return
    l[i] = v
    write.command = ["pkexec", "sh", "-c", logindScript, "sh", l[0], l[1] || l[0], l[2]]
    write.running = true
  }
  Process {
    id: read
    running: true
    command: ["busctl", "get-property", "org.freedesktop.login1", "/org/freedesktop/login1", "org.freedesktop.login1.Manager",
      "HandleLidSwitch", "HandleLidSwitchExternalPower", "HandlePowerKey"]
    stdout: StdioCollector { onStreamFinished: page.logind = text.trim().split("\n").map(l => l.replace(/^s "(.*)"$/, "$1")) }
  }
  // the kernel's charge limit (charge_control_end_threshold), "" where the laptop has none. An ASUS laptop's asusd (when it answers)
  // sets it again at every boot over anything else, so there asusctl changes it; elsewhere it is written as root,
  // with a udev rule that sets it again at boot (firmware forgets it), no rule for 100
  property string chargeLimit: ""
  property bool asus: false
  Process {
    id: readLimit
    running: true
    command: ["sh", "-c", 'asusctl battery info >/dev/null 2>&1 && echo asus; cat /sys/class/power_supply/BAT*/charge_control_end_threshold 2>/dev/null | head -n1']
    stdout: StdioCollector {
      onStreamFinished: {
        const l = text.trim().split("\n")
        page.asus = l[0] === "asus"
        page.chargeLimit = l[l.length - 1] === "asus" ? "" : l[l.length - 1]
      }
    }
  }
  Process { id: writeLimit; onExited: readLimit.running = true }
  readonly property string chargeScript: 'case $1 in [0-9]|[0-9][0-9]|100) ;; *) exit 2 ;; esac; '
    + 'for b in /sys/class/power_supply/BAT*/charge_control_end_threshold; do echo "$1" > "$b"; done; r=/etc/udev/rules.d/99-ringo-charge-limit.rules; '
    + 'if [ "$1" = 100 ]; then rm -f "$r"; else printf \'ACTION=="add", SUBSYSTEM=="power_supply", KERNEL=="BAT[0-9]*", ATTR{charge_control_end_threshold}="%s"\\n\' "$1" > "$r"; fi'
  function setChargeLimit(v) {
    writeLimit.command = asus ? ["asusctl", "battery", "limit", String(v)] : ["pkexec", "sh", "-c", chargeScript, "sh", String(v)]
    writeLimit.running = true
  }
  readonly property string logindScript: 'mkdir -p /etc/systemd/logind.conf.d && printf "[Login]\\nHandleLidSwitch=%s\\nHandleLidSwitchExternalPower=%s\\nHandlePowerKey=%s\\n" "$1" "$2" "$3" '
    + '> /etc/systemd/logind.conf.d/50-ringo.conf && systemctl reload systemd-logind'
  // logind takes a moment to reread: read back after it
  Process { id: write; onExited: reread.restart() }
  Timer { id: reread; interval: 500; onTriggered: read.running = true }
  readonly property var battery: UPower.displayDevice
  spacing: 10

  Section { text: "When idle" }
  Repeater {
    // Config keeps them in this order: moving one pushes its neighbours
    model: [
      { key: "dim", value: "idleDimSeconds", name: "Dim after", from: 1 },
      { key: "lock", value: "idleLockSeconds", name: "Lock after", from: 1 },
      { key: "off", value: "idleScreenOffSeconds", name: "Screen off after", from: 2 },
      { key: "suspend", value: "idleSuspendSeconds", name: "Suspend after", from: 0, hint: "0: never" }
    ]
    Setting {
      id: idle
      required property var modelData
      label: modelData.name
      hint: modelData.hint ?? ""
      Range { value: Config.s[idle.modelData.value] / 60; from: idle.modelData.from; to: 120; suffix: " min"; onMoved: v => Config.setIdleTimer(idle.modelData.key, v * 60) }
    }
  }
  Setting {
    label: "Keep awake now"
    hint: "Holds all four off until turned off or the shell restarts"
    Toggle { checked: KeepAwake.on; onToggled: on => KeepAwake.on = on }
  }

  Section { text: "Lock screen" }
  Process {
    id: fingers
    property bool enrolled: false
    running: true
    environment: ({ LC_ALL: "C" })
    command: ["sh", "-c", 'fprintd-list "$(id -un)" 2>/dev/null | grep -q "^ *- *#"']
    onExited: code => enrolled = code === 0
  }
  Setting {
    label: "Blur"
    Range { value: s.lockBlur; from: 0; to: 64; step: 4; onMoved: v => Config.set("lockBlur", v) }
  }
  Setting {
    label: "Darken"
    Range { value: s.lockDim; from: 0; to: 90; step: 5; suffix: "%"; onMoved: v => Config.set("lockDim", v) }
  }
  Setting {
    label: "Clock"
    hint: "The time and date above the password"
    Toggle { checked: s.lockClock; onToggled: on => Config.set("lockClock", on) }
  }
  Setting {
    label: "Fingerprint"
    hint: fingers.enrolled ? "Unlocks next to the password, which always works" : "Needs fprintd and a finger enrolled with fprintd-enroll"
    Toggle { checked: s.lockFingerprint; enabled: fingers.enrolled || s.lockFingerprint; onToggled: on => Config.set("lockFingerprint", on) }
  }
  Setting {
    label: "Message"
    hint: "A line under the clock, such as who to call if found"
    Field { text: s.lockMessage; placeholder: "None"; onAccepted: t => Config.set("lockMessage", t.trim()) }
  }

  Section { text: "Lid and power button" }
  Setting {
    label: "Closing the lid"
    hint: "On battery"
    Select { options: page.actions; current: page.logind[0]; onPicked: v => page.setLogind(0, v) }
  }
  Setting {
    label: "Closing the lid, plugged in"
    Select { options: page.actions; current: page.logind[1] || page.logind[0]; onPicked: v => page.setLogind(1, v) }
  }
  Setting {
    label: "Power button"
    Select { options: page.actions; current: page.logind[2]; onPicked: v => page.setLogind(2, v) }
  }
  T { text: "systemd-logind handles these: changing one asks for the admin password"; color: Theme.fg4; size: -2 }

  Section { text: "Power profile"; visible: PowerProfiles.profile !== undefined }
  Setting {
    label: "Profile"
    hint: "power-profiles-daemon"
    Select {
      options: [{ value: PowerProfile.PowerSaver, label: "Power saver" }, { value: PowerProfile.Balanced, label: "Balanced" }]
        .concat(PowerProfiles.hasPerformanceProfile ? [{ value: PowerProfile.Performance, label: "Performance" }] : [])
      current: PowerProfiles.profile
      onPicked: v => PowerProfiles.profile = v
    }
  }

  Section { text: "Battery"; visible: battery?.isLaptopBattery ?? false }
  Setting {
    visible: battery?.isLaptopBattery ?? false
    label: "Charge"
    T { text: Math.round((battery?.percentage ?? 0) * 100) + "%  " + UPowerDeviceState.toString(battery?.state ?? 0) }
  }
  Setting {
    visible: (battery?.isLaptopBattery ?? false) && (battery?.healthSupported ?? false)
    label: "Health"
    T { text: Math.round(battery?.healthPercentage ?? 0) + "%" }
  }
  Setting {
    visible: page.chargeLimit !== ""
    label: "Stop charging at"
    hint: "A battery kept below full lasts longer" + (page.asus ? "; asusd keeps it" : "; asks for the admin password")
    Select {
      // a limit set elsewhere (asusctl) is listed too
      options: [...new Set([60, 70, 80, 90, 100, Number(page.chargeLimit) || 100])].sort((a, b) => a - b)
        .map(n => ({ value: String(n), label: n + "%" }))
      current: page.chargeLimit
      onPicked: v => page.setChargeLimit(v)
    }
  }
  Setting {
    visible: battery?.isLaptopBattery ?? false
    label: "Low battery warning"
    Range { value: s.batteryLow; from: s.batteryCritical + 1; to: 50; suffix: "%"; onMoved: v => Config.set("batteryLow", v) }
  }
  Setting {
    visible: battery?.isLaptopBattery ?? false
    label: "Critical level"
    Range { value: s.batteryCritical; from: 2; to: s.batteryLow - 1; suffix: "%"; onMoved: v => Config.set("batteryCritical", v) }
  }
  Setting {
    visible: battery?.isLaptopBattery ?? false
    label: "At the critical level"
    hint: "A minute after the warning, unless plugged in"
    Select {
      options: [{ value: "suspend", label: "Suspend" }, { value: "poweroff", label: "Shut down" }, { value: "none", label: "Only warn" }]
      current: s.batteryAction
      onPicked: v => Config.set("batteryAction", v)
    }
  }
  Item { Layout.fillHeight: true }
}
