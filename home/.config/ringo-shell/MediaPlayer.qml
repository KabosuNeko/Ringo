import Quickshell.Widgets
import QtQuick
import QtQuick.Layouts

Rectangle {
    id: mediaCard
    Layout.fillWidth: true
    implicitHeight: Media.hasPlayer ? 116 : 0
    radius: Theme.radiusLg
    color: Theme.cardBg
    visible: Media.hasPlayer
    clip: true
    border.color: Theme.cardBorder
    border.width: 1

    property real mprisProgress: Media.progress
    property string mprisTimePlayed: formatMprisTime(Media.polledPosition)
    property string mprisTimeTotal: formatMprisTime(Media.polledLength)

    function formatMprisTime(val) {
        let n = Number(val)
        if (isNaN(n) || n <= 0) return "0:00"
        let m = Math.floor(n / 60)
        let s = Math.floor(n % 60)
        return m + ":" + (s < 10 ? "0" : "") + s
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 12
        spacing: 10

        RowLayout {
            Layout.fillWidth: true
            spacing: 12

            Item {
                Layout.preferredWidth: 54
                Layout.preferredHeight: 54

                Rectangle {
                    anchors.centerIn: parent
                    width: parent.width + 4
                    height: parent.height + 4
                    radius: Theme.radiusXl
                    color: Theme.accentSoft
                    opacity: 0.6
                }

                ClippingRectangle {
                    anchors.fill: parent
                    radius: Theme.radiusLg
                    color: Theme.bgD
                    border.width: 1
                    border.color: Theme.cardBorder
                    clip: true

                    Image {
                        id: artImg
                        anchors.fill: parent
                        source: Media.artUrl
                        fillMode: Image.PreserveAspectCrop
                        visible: Media.artUrl !== "" && status !== Image.Error
                        asynchronous: true
                        // album art need not stay decoded once the control center is closed
                        cache: false
                        sourceSize: Qt.size(108 * Config.s.dpiScale, 108 * Config.s.dpiScale)
                    }

                    Text {
                        anchors.centerIn: parent
                        visible: Media.artUrl === "" || artImg.status === Image.Error || artImg.status === Image.Null
                        text: "\uf001"
                        font.family: Theme.nerdFontFamily
                        font.pixelSize: Theme.fontXxl
                        color: Theme.accent
                    }
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 3

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 6

                    Text {
                        text: Media.track !== "" ? Media.track : "Nothing playing"
                        textFormat: Text.PlainText
                        color: Theme.fg
                        font { family: Theme.fontFamily; pixelSize: Theme.fontMd; weight: 700 }
                        elide: Text.ElideRight
                        Layout.fillWidth: true
                    }

                    Rectangle {
                        radius: Theme.radiusXs
                        color: Theme.chipBg
                        implicitHeight: 16
                        implicitWidth: tagText.implicitWidth + 8
                        visible: Media.playing

                        Text {
                            id: tagText
                            anchors.centerIn: parent
                            text: "PLAYING"
                            color: Theme.accent
                            font { family: Theme.fontFamily; pixelSize: Theme.fontXs; weight: 700 }
                        }
                    }
                }

                Text {
                    text: Media.artist !== "" ? Media.artist : "Unknown Artist"
                    textFormat: Text.PlainText
                    color: Theme.fg4
                    font { family: Theme.fontFamily; pixelSize: Theme.fontXs; weight: 500 }
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                }
            }

            RowLayout {
                spacing: 8
                Layout.alignment: Qt.AlignVCenter

                Text {
                    text: "⏮"
                    font.family: Theme.nerdFontFamily
                    font.pixelSize: Theme.fontXl
                    color: prevHover.hovered ? Theme.fg : Theme.fg5
                    Behavior on color { ColorAnimation { duration: Theme.motionFast } }
                    HoverHandler { id: prevHover }
                    MouseArea {
                        Accessible.role: Accessible.Button
                        Accessible.name: "Previous track"
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: Media.prev()
                    }
                }

                Rectangle {
                    Layout.preferredWidth: 34
                    Layout.preferredHeight: 34
                    radius: Theme.radiusXl
                    color: playMouse.pressed ? Qt.darker(Theme.accent, 1.25)
                         : playHover.hovered ? Qt.lighter(Theme.accent, 1.12)
                         : Theme.accent
                    Behavior on color { ColorAnimation { duration: Theme.motionFast } }

                    Text {
                        anchors.centerIn: parent
                        text: Media.playing ? "󰏤" : "󰐊"
                        font.family: Theme.nerdFontFamily
                        font.pixelSize: Theme.fontXl
                        color: Theme.bg
                    }

                    HoverHandler { id: playHover }
                    MouseArea {
                        id: playMouse
                        Accessible.role: Accessible.Button
                        Accessible.name: Media.playing ? "Pause" : "Play"
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: Media.playPause()
                    }
                }

                Text {
                    text: "⏭"
                    font.family: Theme.nerdFontFamily
                    font.pixelSize: Theme.fontXl
                    color: nextHover.hovered ? Theme.fg : Theme.fg5
                    Behavior on color { ColorAnimation { duration: Theme.motionFast } }
                    HoverHandler { id: nextHover }
                    MouseArea {
                        Accessible.role: Accessible.Button
                        Accessible.name: "Next track"
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: Media.next()
                    }
                }
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 4

            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: barMouse.containsMouse ? 6 : 4
                radius: Theme.radiusXs
                color: Theme.bgD
                border.width: 1
                border.color: Theme.cardBorder

                Behavior on Layout.preferredHeight { NumberAnimation { duration: Theme.motionBase; easing.type: Theme.easeOut } }

                Rectangle {
                    width: parent.width * mediaCard.mprisProgress
                    height: parent.height
                    radius: Theme.radiusXs
                    color: Theme.accent
                    Behavior on width { NumberAnimation { duration: Theme.motionProgress; easing.type: Theme.easeLinear } }
                }

                MouseArea {
                    id: barMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: (mouse) => {
                        let len = Media.polledLength
                        if (len <= 0) return
                        let ratio = mouse.x / width
                        Media.seek(ratio * len)
                    }
                }
            }

            RowLayout {
                Layout.fillWidth: true

                Text {
                    text: mediaCard.mprisTimePlayed
                    color: Theme.fg5
                    font { family: Theme.fontFamily; pixelSize: Theme.fontXs; weight: 500 }
                }

                Item { Layout.fillWidth: true }

                Text {
                    text: mediaCard.mprisTimeTotal
                    color: Theme.fg5
                    font { family: Theme.fontFamily; pixelSize: Theme.fontXs; weight: 500 }
                }
            }
        }
    }
}
