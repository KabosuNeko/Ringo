import QtQuick
import QtQuick.Layouts

Rectangle {
    // The numbers tick every second; a fixed slot stops the pill resizing.
    TextMetrics {
        id: pctMetrics
        font { family: Theme.fontFamily; pixelSize: Theme.fontXs; weight: 600 }
        text: "100%"
    }

    component Gauge: RowLayout {
        id: gauge
        property string label
        property int value
        property string unit: "%"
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
                height: parent.height * Math.min(1, gauge.value / 100)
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
            text: gauge.value + gauge.unit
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

    GridLayout {
        anchors.centerIn: parent
        columns: 2
        rowSpacing: 8
        columnSpacing: 14

        Gauge { label: "CPU"; value: SystemMonitor.cpuPercent; barColor: Theme.accent }
        Gauge { label: "RAM"; value: SystemMonitor.ramPercent; barColor: Theme.warning }
        Gauge { label: "DISK"; value: SystemMonitor.diskPercent; barColor: Theme.success }
        Gauge { visible: SystemMonitor.cpuTemp > 0; label: "TEMP"; value: SystemMonitor.cpuTemp; unit: "°"; barColor: Theme.deleting }
    }
}
