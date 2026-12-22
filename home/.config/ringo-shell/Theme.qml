pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick

Singleton {
    id: root

    // surface opacity - matches foot alpha (0.8); niri blurs the layer behind
    property real surfaceOpacity: 0.8

    // accepts a hex string or a color
    function surface(c: color, alpha: real): color {
        return Qt.rgba(c.r, c.g, c.b, alpha)
    }

    // Motion tokens: one timing scale for every transition in the shell.
    readonly property int motionInstant: 60
    readonly property int motionFast: 100
    readonly property int motionBase: 140
    readonly property int motionSlow: 220
    readonly property int motionOverlay: 240
    readonly property int motionProgress: 400
    readonly property int motionBlink: 800

    readonly property int easeOut: Easing.OutCubic
    readonly property int easeInOut: Easing.InOutCubic
    readonly property int easeLinear: Easing.Linear

    // Type scale. fontXs is the floor: anything smaller is unreadable at 1080p.
    readonly property int fontXs: 10
    readonly property int fontSm: 11
    readonly property int fontMd: 12
    readonly property int fontLg: 13
    readonly property int fontXl: 16
    readonly property int fontXxl: 20

    // Corner scale; circles and pills use height / 2 instead.
    readonly property int radiusXs: 3
    readonly property int radiusSm: 6
    readonly property int radiusMd: 8
    readonly property int radiusLg: 10
    readonly property int radiusXl: 16
    readonly property int radiusPanel: 22

    property string fallbackBg: "#161616"
    property string fallbackFg: "#dadada"
    property string fallbackAccent: "#979797"

    // wal keys: special.background/foreground, colors.color1 (~/.cache/wal/colors.json)
    property color walBg: root.fallbackBg
    property color walFg: root.fallbackFg
    property color walAccent: root.fallbackAccent
    // a new wallpaper fades the palette over; the first load at startup does not
    property bool paletteSettled: false
    Behavior on walBg { enabled: root.paletteSettled; ColorAnimation { duration: root.motionProgress; easing.type: root.easeInOut } }
    Behavior on walFg { enabled: root.paletteSettled; ColorAnimation { duration: root.motionProgress; easing.type: root.easeInOut } }
    Behavior on walAccent { enabled: root.paletteSettled; ColorAnimation { duration: root.motionProgress; easing.type: root.easeInOut } }

    property color bg: surface(root.walBg, root.surfaceOpacity)
    property color bg1: surface(Qt.lighter(root.walBg, 1.5), root.surfaceOpacity)
    property color bg2: surface(Qt.lighter(root.walBg, 1.59), root.surfaceOpacity)
    property color bg4: surface(Qt.lighter(root.walBg, 1.82), root.surfaceOpacity)
    property color bg5: surface(Qt.lighter(root.walBg, 2.27), root.surfaceOpacity)
    property color bgD: surface(Qt.darker(root.walBg, 1.1), root.surfaceOpacity)

    property color fg: root.walFg
    property color fg3: Qt.darker(root.walFg, 1.11)
    property color fg4: Qt.darker(root.walFg, 1.38)
    property color fg5: Qt.darker(root.walFg, 1.83)

    property color borderBg: Qt.darker(root.walFg, 2.06)
    property color borderBg1: Qt.darker(root.walFg, 3.03)
    property color borderBg2: Qt.darker(root.walFg, 4.36)
    property color borderBgFocus: Qt.darker(root.walFg, 2.56)

    property color focusBg1: surface(Qt.lighter(root.walBg, 2.09), root.surfaceOpacity)
    property color focusBgL: surface(Qt.lighter(root.walBg, 2.41), root.surfaceOpacity) // L == lighter

    property color focusFg1: Qt.darker(root.walFg, 1.16)

    property string fontFamily: Config.textFontFamily
    property string nerdFontFamily: Config.nerdFontFamily

    // semantic colors stay fixed
    property string warning: "#f9cb41"
    property string deleting: "#e32626"
    property string success: "#4bd25c"
    property string batteryGood: root.success
    property string batteryWarn: root.warning
    property string batteryCritical: root.deleting

    // accent follows pywal color1 (live)
    property string accent: root.walAccent
    // the palette's own colours, to pick an accent or a border from
    property var swatches: []

    FileView {
        id: walColors
        path: Quickshell.env("HOME") + "/.cache/wal/colors.json"
        watchChanges: true
        blockLoading: true
        onFileChanged: {
            reload()
            // reload() is async: text() here still holds the old content, hence onLoaded below
        }
        onLoaded: {
            root.applyWal()
        }
    }

    readonly property string ownAccent: /^#[0-9a-f]{6}$/i.test(Config.s.accentColor) ? Config.s.accentColor : ""
    onOwnAccentChanged: applyWal()

    function applyWal(): void {
        try {
            var text = walColors.text()
            if (text !== "") {
                var data = JSON.parse(text)
                if (data && data.colors) {
                    if (data.special && data.special.background) root.walBg = data.special.background
                    if (data.special && data.special.foreground) root.walFg = data.special.foreground
                    root.swatches = Array.from({ length: 16 }, (_, i) => data.colors["color" + i]).filter((c, i, all) => c && all.indexOf(c) === i)
                    if (data.colors.color1) root.walAccent = root.ownAccent || data.colors.color1
                    return
                }
            }
        } catch (e) {
            console.log("pywal colors.json parse error:", e)
        }
        root.walBg = root.fallbackBg
        root.walFg = root.fallbackFg
        root.walAccent = root.fallbackAccent
    }

    Component.onCompleted: {
        applyWal()
        Qt.callLater(() => root.paletteSettled = true)
    }

    property color cardBg: surface(Qt.lighter(root.walBg, 1.25), root.surfaceOpacity * 0.95)
    property color menuBg: Qt.lighter(root.walBg, 1.25) // lists over other text: opaque
    property color cardBorder: Qt.alpha(root.walFg, 0.09)
    property color chipBg: Qt.alpha(root.walFg, 0.06)
    property color chipBgHover: Qt.alpha(root.walFg, 0.12)
    property color chipBorder: Qt.alpha(root.walFg, 0.08)
    property color accentSoft: surface(root.walAccent, 0.18)
}