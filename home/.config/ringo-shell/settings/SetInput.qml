import QtQuick
import QtQuick.Layouts
import Quickshell.Io
import qs

ColumnLayout {
  id: page
  readonly property var s: Config.s
  property bool hasTouchpad: false
  spacing: 10

  Process {
    running: true
    command: ["grep", "-qi", "touchpad", "/proc/bus/input/devices"]
    onExited: code => page.hasTouchpad = code === 0
  }

  Section { text: "Keyboard" }
  Setting {
    label: "Repeat delay"
    hint: "How long a held key waits before repeating"
    Range { value: page.s.repeatDelay; from: 150; to: 1000; step: 10; suffix: " ms"; onMoved: v => Config.set("repeatDelay", v) }
  }
  Setting {
    label: "Repeat rate"
    Range { value: page.s.repeatRate; from: 10; to: 80; suffix: "/s"; onMoved: v => Config.set("repeatRate", v) }
  }
  Setting {
    label: "Layouts"
    hint: "XKB names, comma separated: us,de. Vietnamese typing is fcitx5's job"
    Field { text: page.s.kbLayout; placeholder: "us"; onAccepted: t => Config.set("kbLayout", t.trim() || "us") }
  }
  Setting {
    label: "Options"
    hint: "Switching layouts and remaps"
    Select {
      options: [{ value: "", label: "None" }, { value: "grp:alt_shift_toggle", label: "Alt+Shift switches layout" },
                { value: "grp:win_space_toggle", label: "Super+Space switches layout" }, { value: "caps:escape", label: "Caps Lock is Escape" },
                { value: "ctrl:nocaps", label: "Caps Lock is Ctrl" }, { value: "caps:swapescape", label: "Swap Caps Lock and Escape" }]
      current: page.s.kbOptions
      onPicked: v => Config.set("kbOptions", v)
    }
  }

  Setting {
    label: "Num Lock at login"
    Toggle { checked: page.s.numlock; onToggled: c => Config.set("numlock", c) }
  }

  Section { text: "Mouse" }
  Setting {
    label: "Focus follows the pointer"
    Toggle { checked: page.s.focusFollowsMouse; onToggled: c => Config.set("focusFollowsMouse", c) }
  }
  Setting {
    label: "Pointer speed"
    Range { value: page.s.pointerSpeed; from: -1; to: 1; step: 0.1; decimals: 1; onMoved: v => Config.set("pointerSpeed", v) }
  }
  Setting {
    label: "Flat acceleration"
    hint: "The pointer moves as far as the hand, fast or slow: for games and drawing"
    Toggle { checked: page.s.pointerFlat; onToggled: c => Config.set("pointerFlat", c) }
  }
  Setting {
    label: "Left handed"
    hint: "Mouse and touchpad"
    Toggle { checked: page.s.leftHanded; onToggled: c => Config.set("leftHanded", c) }
  }

  ColumnLayout {
    visible: page.hasTouchpad
    Layout.fillWidth: true
    spacing: 10

    Section { text: "Touchpad" }
    Setting {
      label: "Speed"
      Range { value: page.s.touchpadSpeed; from: -1; to: 1; step: 0.1; decimals: 1; onMoved: v => Config.set("touchpadSpeed", v) }
    }
    Setting {
      label: "Natural scrolling"
      hint: "Content follows the fingers; a mouse wheel keeps its usual direction"
      Toggle { checked: page.s.naturalScroll; onToggled: c => Config.set("naturalScroll", c) }
    }
    Setting {
      label: "Scrolling"
      Select {
        options: [{ value: false, label: "Two fingers" }, { value: true, label: "Along the edge" }]
        current: page.s.edgeScroll
        onPicked: v => Config.set("edgeScroll", v)
      }
    }
    Setting {
      label: "Tap to click"
      hint: "One finger clicks, two right-click, three middle-click"
      Toggle { checked: page.s.tapToClick; onToggled: c => Config.set("tapToClick", c) }
    }
    Setting {
      label: "Tap and drag"
      hint: "Tap, then touch again and move to drag"
      Toggle { checked: page.s.tapDrag; onToggled: c => Config.set("tapDrag", c) }
    }
    Setting {
      label: "Right click"
      hint: "When the pad is pressed down"
      Select {
        options: [{ value: false, label: "Bottom-right corner" }, { value: true, label: "Two-finger press" }]
        current: page.s.clickFingers
        onPicked: v => Config.set("clickFingers", v)
      }
    }
    Setting {
      label: "Off while typing"
      hint: "Ignores a palm on the pad while keys are pressed"
      Toggle { checked: page.s.typingOff; onToggled: c => Config.set("typingOff", c) }
    }
  }
  Item { Layout.fillHeight: true }
}
