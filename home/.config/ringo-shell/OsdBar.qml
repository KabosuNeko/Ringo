import QtQuick
import QtQuick.Layouts

Item {
    id: root

    property string iconColor: ""
    property bool active: false
    property string icon: ""
    property real percent: 0 // 0.0 - 1.0
    property string valueText: "" // e.g. "muted" or "72%" or "charging"
    property int spacing: 10

    property int barWidth: 110

    anchors.centerIn: parent
    opacity: active ? 1 : 0
    visible: opacity > 0
    Behavior on opacity { NumberAnimation { duration: Theme.motionBase } }

    RowLayout {
        anchors.centerIn: parent
        spacing: root.spacing

        Text {
            text: root.icon
            color: root.iconColor || Theme.fg
            font { family: Theme.nerdFontFamily; pixelSize: Theme.fontLg }
        }

        Rectangle {
            Layout.preferredWidth: root.barWidth; Layout.preferredHeight: 8
            radius: 4
            color: Theme.cardBg
            border.width: 1
            border.color: Theme.cardBorder
            visible: root.barWidth > 0

            Rectangle {
                width: parent.width * root.percent
                height: parent.height
                radius: 4
                color: Theme.accent
                Behavior on width {
                    NumberAnimation {
                        duration: Theme.motionFast
                        easing.type: Theme.easeOut
                    }
                }
            }
        }

        Text {
            text: root.valueText
            color: Theme.fg
            font { family: Theme.fontFamily; pixelSize: Theme.fontXs; weight: 600 }
        }
    }
}
