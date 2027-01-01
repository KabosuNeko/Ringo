import QtQuick

Text {
  id: root
  signal toggleCalendar()
  text: Qt.formatDateTime(clock.date, "hh:mm a ddd, dd MMM yyyy")
  color: Theme.fg3
  font { family: Theme.fontFamily; weight: 500; pixelSize: Theme.fontXs; letterSpacing: -0.2 }

  MouseArea {
    anchors.fill: parent
    cursorShape: Qt.PointingHandCursor
    onClicked: root.toggleCalendar()
  }
}
