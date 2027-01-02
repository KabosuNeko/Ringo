import QtQuick
import QtQuick.Layouts

Item {
    id: root

    property string iconColor: ""
    property bool active: false
    property string icon: ""
    property real percent: 0 // 0.0 - 1.0
    property bool hasBar: true
    property bool dimmed: false
    property string valueText: "" // e.g. "muted" or "72%" or "charging"

    anchors.fill: parent
    opacity: active ? 1 : 0
    visible: opacity > 0
    Behavior on opacity { NumberAnimation { duration: Theme.motionBase } }

    RowLayout {
        anchors.centerIn: parent
        width: root.hasBar ? parent.width - 28 : implicitWidth
        spacing: root.hasBar ? 10 : 5

        Text {
            text: root.icon
            color: root.iconColor || Theme.fg
            font { family: Theme.nerdFontFamily; pixelSize: Theme.fontLg * Config.s.pillScale }
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 4
            radius: height / 2
            color: Theme.chipBgHover
            visible: root.hasBar

            Rectangle {
                width: parent.width * Math.min(1, root.percent)
                height: parent.height
                radius: height / 2
                color: Theme.accent
                opacity: root.dimmed ? 0.4 : 1
                Behavior on width {
                    NumberAnimation {
                        duration: Theme.motionFast
                        easing.type: Theme.easeOut
                    }
                }
            }
        }

        Text {
            // as wide as "muted", so the bar keeps its length from 9% to 100%
            Layout.minimumWidth: root.hasBar ? 38 * Theme.textScale * Config.s.pillScale : 0
            horizontalAlignment: Text.AlignRight
            text: root.valueText
            color: Theme.fg
            font { family: Theme.fontFamily; pixelSize: Theme.fontXs * Config.s.pillScale; weight: 600 }
        }
    }
}
