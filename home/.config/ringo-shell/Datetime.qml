import QtQuick

Item {
  id: root
  implicitWidth: dateLabel.implicitWidth
  implicitHeight: dateLabel.implicitHeight

  property string dateFg: Theme.fg4
  signal toggleCalendar

  Text {
    id: dateLabel
    text: Qt.formatDateTime(clock.date, "hh:mm a ddd, dd MMM yyyy")
    color: dateFg
    font { family: Theme.fontFamily; weight: 500; pixelSize: Theme.fontXs; letterSpacing: -0.2 }

    MouseArea {
      anchors.fill: parent
      cursorShape: Qt.PointingHandCursor
      onClicked: root.toggleCalendar()
    }
  }
}
