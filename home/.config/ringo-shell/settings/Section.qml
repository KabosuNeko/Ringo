import QtQuick
import QtQuick.Layouts
import qs

// A settings page's section heading, set apart from what is above it
T {
  font.bold: true
  color: Theme.accent
  size: 1
  Layout.topMargin: parent?.children[0] === this ? 0 : 16
}
