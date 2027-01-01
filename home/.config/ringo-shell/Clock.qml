import QtQuick

Text {
  id: root

  property int fontSize: Theme.fontXs * Config.s.pillScale

  text: Qt.formatDateTime(clock.date, Config.s.clockFormat)
  color: Theme.fg

  font {
    family: Theme.fontFamily
    weight: 600
    pixelSize: root.fontSize
    letterSpacing: -0.2
  }
}
