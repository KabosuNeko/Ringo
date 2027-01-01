import QtQuick
import QtQuick.Layouts
import qs

ColumnLayout {
  spacing: 10
  function policy(change: var): void {
    const p = Object.assign({ time: Config.notificationDisplayTime, max: Config.maxNotificationsInStack, once: Config.avoidDuplicateNotifications, osd: Config.osdDuration }, change)
    Config.setNotificationPolicy(p.time, p.max, p.once, p.osd)
  }

  Setting {
    label: "Quiet mode"
    hint: "No popups; critical notifications still show"
    Toggle { checked: Notifier.dndEnabled; onToggled: on => Notifier.dndEnabled = on }
  }
  Setting {
    label: "Quiet at night"
    hint: Config.s.quietHours ? "24-hour HH:MM, applied on Enter" : "Quiet mode by itself between two times"
    RowLayout {
      id: hours
      readonly property var time: /^([01]\d|2[0-3]):[0-5]\d$/
      spacing: 8
      Field { visible: Config.s.quietHours; implicitWidth: 80; text: Config.s.quietStart; onAccepted: t => { if (hours.time.test(t.trim())) Config.set("quietStart", t.trim()) } }
      T { visible: Config.s.quietHours; text: "to"; color: Theme.fg4 }
      Field { visible: Config.s.quietHours; implicitWidth: 80; text: Config.s.quietEnd; onAccepted: t => { if (hours.time.test(t.trim())) Config.set("quietEnd", t.trim()) } }
      Toggle { checked: Config.s.quietHours; onToggled: on => Config.set("quietHours", on) }
    }
  }
  Setting {
    label: "Quiet while recording"
    hint: "No popups in a screen recording"
    Toggle { checked: Config.s.quietRecording; onToggled: on => Config.set("quietRecording", on) }
  }
  Setting {
    label: "Sound"
    hint: "A short chime with each popup"
    Toggle { checked: Config.s.notificationSound; onToggled: on => Config.set("notificationSound", on) }
  }
  Setting {
    label: "Popups"
    hint: Config.s.notificationPosition === "island" ? "They grow out of the bar, one at a time" : "On the focused screen"
    Select {
      options: [{ value: "island", label: "On the bar" }, { value: "top-left", label: "Top left" }, { value: "top-right", label: "Top right" },
                { value: "bottom-left", label: "Bottom left" }, { value: "bottom-right", label: "Bottom right" }]
      current: Config.s.notificationPosition
      onPicked: v => Config.set("notificationPosition", v)
    }
  }
  Setting {
    visible: Config.s.notificationPosition !== "island"
    label: "Shown at once"
    hint: "More wait their turn"
    Range { value: Config.s.notificationCount; from: 1; to: 5; onMoved: v => Config.set("notificationCount", v) }
  }
  Setting {
    label: "Popup width"
    Range { value: Config.s.notificationWidth; from: 280; to: 480; step: 20; suffix: " px"; onMoved: v => Config.set("notificationWidth", v) }
  }
  Setting {
    label: "Popup time"
    Range { value: Config.notificationDisplayTime / 1000; from: 1; to: 15; suffix: " s"; onMoved: v => policy({ time: v * 1000 }) }
  }
  Setting {
    label: "Kept in the history"
    Range { value: Config.maxNotificationsInStack; from: 5; to: 100; step: 5; onMoved: v => policy({ max: v }) }
  }
  Setting {
    label: "Collapse repeats"
    hint: "The same notification again counts up instead of adding a row"
    Toggle { checked: Config.avoidDuplicateNotifications; onToggled: on => policy({ once: on }) }
  }
  Setting {
    label: "Volume and brightness"
    hint: "How long the island shows a change"
    Range { value: Config.osdDuration / 1000; from: 0.2; to: 5; step: 0.1; decimals: 1; suffix: " s"; onMoved: v => policy({ osd: v * 1000 }) }
  }
  Setting {
    label: "Try it"
    Button { text: "Send one"; onClicked: Notifier.post("Ringo", "This is what a notification looks like", "preferences-system-notifications") }
  }

  Section { text: "Apps" }
  T { Layout.fillWidth: true; text: Notifier.apps.length === 0 ? "Apps show up here once they notify" : "Off: no popup, it still lands in the history"; color: Theme.fg4; size: -2 }
  Repeater {
    model: Notifier.apps
    Setting {
      required property string modelData
      label: modelData
      Toggle { checked: !Notifier.muted.includes(modelData); onToggled: on => Notifier.setMuted(modelData, !on) }
    }
  }
  Item { Layout.fillHeight: true }
}
