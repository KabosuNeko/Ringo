import QtQuick
import qs

// Text in the shell's font; `size` offsets the base size
Text {
  property int size: 0
  color: Theme.fg
  font.family: Theme.fontFamily
  font.pixelSize: Theme.fontMd + size
  elide: Text.ElideRight
}
