import QtQuick
import QtQuick.Layouts
import qs

ColumnLayout {
  id: page
  readonly property var s: Config.s
  spacing: 10

  Section { text: "Screenshots" }
  Setting {
    label: "Folder"
    hint: "Print: a region, Ctrl+Print: the screen, Alt+Print: the window; always copied too"
    Field { text: page.s.screenshotDir; placeholder: "~/Pictures/Screenshots"; onAccepted: t => Config.set("screenshotDir", t.trim() || "~/Pictures/Screenshots") }
  }
  Setting {
    label: "File name"
    hint: "strftime: %Y year, %m month, %d day, %H-%M-%S time"
    Field { text: page.s.screenshotName; placeholder: "screenshot_%Y-%m-%d_%H-%M-%S"; onAccepted: t => Config.set("screenshotName", t.trim() || "screenshot_%Y-%m-%d_%H-%M-%S") }
  }

  Section { text: "Screen recording" }
  Setting {
    label: "Folder"
    hint: "Super+F11 or Super+Shift+R starts and stops it, and asks for the sound"
    Field { text: page.s.recordDir; placeholder: "~/Videos"; onAccepted: t => Config.set("recordDir", t.trim() || "~/Videos") }
  }
  Setting {
    label: "File name"
    hint: "strftime, as for screenshots"
    Field { text: page.s.recordName; placeholder: "recording_%Y%m%d_%H%M%S"; onAccepted: t => Config.set("recordName", t.trim() || "recording_%Y%m%d_%H%M%S") }
  }
  Setting {
    label: "Record"
    hint: page.s.recordRegion ? "Picked with the mouse when recording starts (slurp)" : ""
    Select {
      options: [{ value: false, label: "The focused screen" }, { value: true, label: "A region" }]
      current: page.s.recordRegion
      onPicked: v => Config.set("recordRegion", v)
    }
  }
  Setting {
    label: "Frame rate"
    hint: "At most; a still screen records less"
    Select { options: [30, 60, 120, 144].map(f => ({ value: f, label: f + " fps" })); current: page.s.recordFps; onPicked: v => Config.set("recordFps", v) }
  }
  Setting {
    label: "Quality"
    Select {
      options: [{ value: "2 MB", label: "Medium (2 MB/s)" }, { value: "5 MB", label: "High (5 MB/s)" }, { value: "10 MB", label: "Very high (10 MB/s)" }, { value: "20 MB", label: "Ultra (20 MB/s)" }]
      current: page.s.recordQuality
      onPicked: v => Config.set("recordQuality", v)
    }
  }
  Setting {
    label: "Record the cursor"
    Toggle { checked: page.s.recordCursor; onToggled: on => Config.set("recordCursor", on) }
  }
  Item { Layout.fillHeight: true }
}
