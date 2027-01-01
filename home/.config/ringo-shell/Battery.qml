import QtQuick
import QtQuick.Layouts

// The battery, its level and the time left; a plug on a desktop. box is shell.qml's, resolved through the context chain
RowLayout {
  property int fontSize
  spacing: 4 * Config.paddingScale

  Text {
    text: box.batteryIcon
    color: box.batteryIconColor
    font { family: Theme.nerdFontFamily; pixelSize: box.hasBattery ? fontSize : fontSize + 2 }
  }

  Text {
    visible: box.hasBattery
    text: box.batteryLevel + "%"
    color: Theme.fg
    font { family: Theme.fontFamily; weight: 500; pixelSize: fontSize }
  }

  Text {
    visible: box.hasBattery && box.batteryTime !== ""
    text: box.batteryTime
    color: Theme.fg4
    font { family: Theme.fontFamily; pixelSize: fontSize }
  }
}
