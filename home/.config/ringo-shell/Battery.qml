import QtQuick
import QtQuick.Layouts

// The battery and its level; a plug on a desktop. box is shell.qml's, resolved through the context chain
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
}
