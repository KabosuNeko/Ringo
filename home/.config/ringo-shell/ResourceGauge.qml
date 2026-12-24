import QtQuick
import QtQuick.Layouts

Rectangle {
    // Percentages tick every second; a fixed slot stops the pill resizing.
    TextMetrics {
        id: pctMetrics
        font { family: Theme.fontFamily; pixelSize: Theme.fontXs; weight: 600 }
        text: "100%"
    }

    component Gauge: RowLayout {
        id: gauge
        property string label
        property int percent
        property color barColor
        Layout.fillWidth: true
        spacing: 5

        Rectangle {
            Layout.preferredWidth: 4
            Layout.preferredHeight: 16
            radius: Theme.radiusXs
            color: Theme.chipBg

            Rectangle {
                anchors.bottom: parent.bottom
                width: parent.width
                height: parent.height * (gauge.percent / 100)
                radius: Theme.radiusXs
                color: gauge.barColor
                Behavior on height { NumberAnimation { duration: Theme.motionBase; easing.type: Theme.easeOut } }
            }
        }

        Text {
            Layout.alignment: Qt.AlignVCenter
            text: gauge.label
            color: Theme.fg
            font { family: Theme.fontFamily; pixelSize: Theme.fontXs; weight: 600; letterSpacing: 0.5 }
        }

        Text {
            Layout.alignment: Qt.AlignVCenter
            text: gauge.percent + "%"
            color: Theme.fg4
            font { family: Theme.fontFamily; pixelSize: Theme.fontXs; weight: 600 }
            Layout.preferredWidth: pctMetrics.width
            horizontalAlignment: Text.AlignRight
        }
    }

    radius: Theme.radiusLg
    color: Theme.cardBg
    border.width: 1
    border.color: Theme.cardBorder

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 10
        spacing: 4

        RowLayout {
            Layout.fillWidth: true
            // the card is wider than this row's content, and a ColumnLayout does
            // not stretch a nested layout across it: without this the CPU/RAM
            // block hugs the left edge while the network card's spans its card
            Layout.alignment: Qt.AlignHCenter
            spacing: 14

            Gauge { label: "CPU"; percent: SystemMonitor.cpuPercent; barColor: Theme.accent }
            Gauge { label: "RAM"; percent: SystemMonitor.ramPercent; barColor: Theme.warning }
        }
    }
}
