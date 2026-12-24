import QtQuick
import QtQuick.Layouts
import Quickshell.Io
import qs

ColumnLayout {
  id: page
  readonly property var s: Config.s
  property var apps: [] // app ids of the open windows
  spacing: 10

  Process {
    running: true
    command: ["niri", "msg", "--json", "windows"]
    stdout: StdioCollector {
      onStreamFinished: if (text.trim() !== "")
        page.apps = [...new Set(JSON.parse(text).map(w => w.app_id).filter(id => id))].sort()
    }
  }

  Section { text: "Tiling" }
  Setting {
    label: "Gaps"
    Range { value: page.s.gaps; from: 0; to: 40; suffix: " px"; onMoved: v => Config.set("gaps", v) }
  }
  Setting {
    label: "New column width"
    hint: "Of the screen, for windows without a rule of their own"
    Range { value: page.s.columnWidth; from: 0.25; to: 1; step: 0.05; decimals: 2; onMoved: v => Config.set("columnWidth", v) }
  }
  Setting {
    label: "Centre the focused column"
    Select {
      options: [{ value: "never", label: "Never" }, { value: "always", label: "Always" }, { value: "on-overflow", label: "When it does not fit beside the last" }]
      current: page.s.centerFocused
      onPicked: v => Config.set("centerFocused", v)
    }
  }

  Section { text: "Look" }
  Setting {
    label: "Border"
    hint: "Round the focused window; 0: none"
    Range { value: page.s.borderWidth; from: 0; to: 8; suffix: " px"; onMoved: v => Config.set("borderWidth", v) }
  }
  Setting {
    visible: page.s.borderWidth > 0
    label: "Border colour"
    ColorPick { value: page.s.borderColor; choices: [{ value: "accent", label: "Accent" }]; onPicked: v => Config.set("borderColor", v) }
  }
  Setting {
    label: "Rounded corners"
    Range { value: page.s.cornerRadius; from: 0; to: 24; suffix: " px"; onMoved: v => Config.set("cornerRadius", v) }
  }
  Setting {
    label: "Shadows"
    Toggle { checked: page.s.shadows; onToggled: on => Config.set("shadows", on) }
  }
  Setting {
    label: "Blur behind translucent windows"
    Toggle { checked: page.s.blur; onToggled: on => Config.set("blur", on) }
  }
  Setting {
    label: "Focused window opacity"
    Range { value: page.s.activeOpacity; from: 0.5; to: 1; step: 0.05; decimals: 2; onMoved: v => Config.set("activeOpacity", v) }
  }
  Setting {
    label: "Other windows opacity"
    Range { value: page.s.inactiveOpacity; from: 0.5; to: 1; step: 0.05; decimals: 2; onMoved: v => Config.set("inactiveOpacity", v) }
  }

  Section { text: "App opacity" }
  T { Layout.fillWidth: true; text: "Open apps and the ones already set; 100% goes back to the opacities above"; color: Theme.fg4; size: -2 }
  Repeater {
    model: [...new Set(page.apps.concat(Object.keys(NiriSettings.appOpacity)))].sort()
    Setting {
      required property string modelData
      label: modelData
      Range { value: NiriSettings.appOpacity[modelData] ?? 100; from: 20; to: 100; step: 5; suffix: "%"; onMoved: v => NiriSettings.setAppOpacity(modelData, v) }
    }
  }
  Item { Layout.fillHeight: true }
}
