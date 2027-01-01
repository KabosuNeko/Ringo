import QtQuick
import QtQuick.Layouts
import qs

ColumnLayout {
  id: page
  readonly property var clockFormats: ["hh:mm", "hh:mm:ss", "h:mm AP", "ddd hh:mm", "dd/MM hh:mm"]
  property bool customClock: !clockFormats.includes(Config.s.clockFormat)
  spacing: 10

  Section { text: "Size" }
  Setting {
    label: "Text and icons"
    Range { value: Config.s.pillScale; from: 0.8; to: 2; step: 0.1; decimals: 1; suffix: "x"; onMoved: v => Config.set("pillScale", v) }
  }
  Setting {
    label: "Space above"
    Range { value: Config.s.pillTopMargin; from: 0; to: 40; suffix: " px"; onMoved: v => Config.set("pillTopMargin", v) }
  }
  Setting {
    label: "Room kept for it"
    hint: "Windows start this far below the island's top"
    Range { value: Config.s.pillBottomMargin; from: 0; to: 80; suffix: " px"; onMoved: v => Config.set("pillBottomMargin", v) }
  }

  Section { text: "Clock" }
  Setting {
    label: "Format"
    Select {
      options: page.clockFormats.map(f => ({ value: f, label: Qt.formatDateTime(new Date(), f) })).concat([{ value: "custom", label: "Custom" }])
      current: page.customClock ? "custom" : Config.s.clockFormat
      onPicked: v => { page.customClock = v === "custom"; if (v !== "custom") Config.set("clockFormat", v) }
    }
  }
  Setting {
    visible: page.customClock
    label: "Custom format"
    hint: "Qt date format: dd day, MMM month, ddd weekday, hh:mm 24h, h:mm AP 12h, ss seconds; Enter saves"
    Field { text: Config.s.clockFormat; placeholder: "hh:mm"; onAccepted: t => Config.set("clockFormat", t.trim() || "hh:mm") }
  }

  Section { text: "Shown on the bar" }
  Repeater {
    model: [
      { key: "barDate", name: "Date" },
      { key: "barWeather", name: "Weather" },
      { key: "barBell", name: "Notifications", hint: "Also the way to the control center with the mouse" },
      { key: "barBatteryAlways", name: "Battery at every level", hint: "Off: only from 20% down" }
    ]
    Setting {
      id: row
      required property var modelData
      label: modelData.name
      hint: modelData.hint ?? ""
      Toggle { checked: Config.s[row.modelData.key]; onToggled: on => Config.set(row.modelData.key, on) }
    }
  }

  Section { text: "Weather" }
  Setting {
    label: "Location"
    hint: "A city; the night light follows it"
    Field { text: Config.s.weatherLocation; placeholder: "Ho Chi Minh City"; onAccepted: t => { Config.set("weatherLocation", t.trim()); WeatherController.refresh() } }
  }
  Setting {
    label: "Unit"
    Select {
      options: [{ value: "metric", label: "Celsius (°C)" }, { value: "imperial", label: "Fahrenheit (°F)" }]
      current: Config.s.weatherUnits
      onPicked: v => Config.set("weatherUnits", v)
    }
  }
  Setting {
    label: "Refresh every"
    Range { value: Config.s.weatherRefreshInterval / 60000; from: 10; to: 180; step: 10; suffix: " min"; onMoved: v => Config.set("weatherRefreshInterval", v * 60000) }
  }
  Setting {
    label: "Now"
    hint: WeatherController.errorMessage || (WeatherController.loading ? "Loading…" : WeatherController.condition + ", " + Math.round(WeatherController.temp) + "°")
    Button { text: "Refresh"; onClicked: WeatherController.refresh() }
  }
  Item { Layout.fillHeight: true }
}
