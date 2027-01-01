import QtQuick

Item {
  id: root
  signal toggleWeather()

  implicitWidth: row.implicitWidth
  implicitHeight: row.implicitHeight

  property string weatherFg: Theme.fg4
  property int fontSize: Theme.fontXs * Config.s.pillScale
  property bool showUnit: true

  Row {
    id: row
    anchors.centerIn: parent
    spacing: 5

    Text {
      text: WeatherController.iconGlyph
      color: weatherFg
      font { family: Theme.nerdFontFamily; pixelSize: root.fontSize }
      anchors.verticalCenter: parent.verticalCenter
    }
    Text {
      text: WeatherController.loading
            ? "--"
            : Math.round(WeatherController.temp) + "°" + (root.showUnit ? (Config.s.weatherUnits === "metric" ? "C" : "F") : "")
      color: weatherFg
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
