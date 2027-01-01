pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "weather.js" as Weather

// Weather from wttr.in; the last answer is cached for the next start.
Singleton {
  id: root

  property bool active: false // polls only while something shows it
  readonly property bool loading: fetch.running
  property string errorMessage: ""
  property date lastUpdated: new Date()

  property string json: cache.text()
  readonly property var report: Weather.parse(json, Config.s.weatherUnits)
  readonly property real temp: report?.temp ?? 0
  readonly property real feelsLike: report?.feelsLike ?? 0
  readonly property int humidity: report?.humidity ?? 0
  readonly property real windSpeed: report?.windSpeed ?? 0
  readonly property string windUnit: report?.windUnit ?? ""
  readonly property string condition: report?.condition ?? ""
  readonly property string iconGlyph: report?.iconGlyph ?? "\ue312"
  readonly property string iconColor: report?.iconColor ?? "#9aa0a6"
  readonly property string sunrise: report?.sunrise ?? ""
  readonly property string sunset: report?.sunset ?? ""
  readonly property var forecast: report?.forecast ?? []
  // the night light follows the same place
  readonly property real latitude: report?.latitude ?? 0
  readonly property real longitude: report?.longitude ?? 0

  readonly property string location: Config.s.weatherLocation.trim()
  onLocationChanged: refresh()

  function refresh(): void {
    if (location === "") {
      errorMessage = "No location set"
      return
    }
    errorMessage = ""
    if (fetch.running) return // onExited notices a new location
    fetch.location = location
    fetch.running = true
  }

  Process {
    id: fetch
    property string location: ""
    command: ["curl", "-fsSL", "-m", "15", "-A", "ringo-shell/1.0",
              `https://wttr.in/${encodeURIComponent(location)}?format=j1`]
    stdout: StdioCollector { id: body }
    onExited: code => {
      if (location !== root.location) { // changed meanwhile
        Qt.callLater(root.refresh)
      } else if (code !== 0) {
        root.errorMessage = "Weather fetch failed."
      } else if (!Weather.parse(body.text, Config.s.weatherUnits)) {
        root.errorMessage = "Weather parse failed"
      } else {
        root.json = body.text
        root.lastUpdated = new Date()
        cache.setText(body.text)
      }
    }
  }

  Timer {
    interval: Config.s.weatherRefreshInterval
    repeat: true
    running: root.active && Config.s.weatherRefreshInterval > 0
    onTriggered: root.refresh()
  }

  FileView {
    id: cache
    path: Quickshell.env("HOME") + "/.cache/ringo/weather.json"
    blockLoading: true
    printErrors: false
  }
}
