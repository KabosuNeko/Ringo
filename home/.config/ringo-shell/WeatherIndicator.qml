import QtQuick

Item {
  id: root
  signal toggleWeather()

  implicitWidth: row.implicitWidth
  implicitHeight: row.implicitHeight

  readonly property int fontSize: Theme.fontXs * Config.s.pillScale
  property bool showUnit: true

  Row {
    id: row
    anchors.centerIn: parent
    spacing: 5

    Text {
      text: WeatherController.iconGlyph
      color: Theme.fg4
      font { family: Theme.nerdFontFamily; pixelSize: root.fontSize }
      anchors.verticalCenter: parent.verticalCenter
    }
    Text {
      text: WeatherController.loading
            ? "--"
            : Math.round(WeatherController.temp) + "°" + (root.showUnit ? (Config.s.weatherUnits === "metric" ? "C" : "F") : "")
      color: Theme.fg4
      font { family: Theme.fontFamily; pixelSize: root.fontSize; weight: 500 }
      anchors.verticalCenter: parent.verticalCenter
    }
  }

  MouseArea {
    anchors.fill: parent
    cursorShape: Qt.PointingHandCursor
    onClicked: root.toggleWeather()
  }
}
