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

    // Text keeps 4.5:1 (WCAG AA) on an opaque panel and card, whatever pywal made of the wallpaper.
    // shortcut: a pale window behind the 0.8 surfaces still lowers it, raise surfaceOpacity if that matters.
    function luminance(c: color): real {
        const part = v => v <= 0.04045 ? v / 12.92 : Math.pow((v + 0.055) / 1.055, 2.4)
        return 0.2126 * part(c.r) + 0.7152 * part(c.g) + 0.0722 * part(c.b)
    }
    function worstContrast(c: color, backs: var): real {
        const l = luminance(c)
        return Math.min(...backs.map(b => (Math.max(l, b) + 0.05) / (Math.min(l, b) + 0.05)))
    }
    // luminance of a panel and a card
    readonly property var panels: [root.walBg, root.menuBg].map(luminance)
    readonly property color textEnd: worstContrast("white", panels) >= worstContrast("black", panels) ? "white" : "black"
    // c, made lighter (or darker) in its own hue, then mixed with white (or black), only as far as it takes;
    // 4.6 because colours round to 8 bits
    function readable(c: color): color {
        const short = mixed => worstContrast(mixed, root.panels) < 4.6
        const up = Qt.colorEqual(root.textEnd, "white")
        let hue = c
        for (let by = 1.05; by <= 3 && short(hue); by += 0.05) hue = up ? Qt.lighter(c, by) : Qt.darker(c, by)
        let mixed = hue
        for (let i = 1; i <= 40 && short(mixed); i++) mixed = Qt.tint(hue, Qt.alpha(root.textEnd, i / 40))
        return mixed
    }

    property color fg: readable(root.walFg)
    property color fg3: readable(Qt.darker(root.walFg, 1.11))
    property color fg4: readable(Qt.darker(root.walFg, 1.38))
    property color fg5: readable(Qt.darker(root.walFg, 1.83))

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
    property string accent: readable(root.walAccent)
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

    function reload(): void { walColors.reload() }

    // colours of a wallpaper the picker looks at, in the shape of colors.json
    property var preview: null
    onPreviewChanged: applyWal()

    function applyWal(): void {
        try {
            var text = walColors.text()
            if (text !== "" || root.preview) {
                var data = root.preview ?? JSON.parse(text)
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

    property color cardBg: surface(root.menuBg, root.surfaceOpacity * 0.95)
    // Lists over other text: opaque. White reads at 4.5:1 up to a luminance of 0.18, black from 0.18: a panel just
    // below that must not get a card just above it.
    property color menuBg: {
        for (let by = 1.25; by > 1; by -= 0.05) {
            const card = Qt.lighter(root.walBg, by)
            if (luminance(root.walBg) >= 0.18 || luminance(card) < 0.18) return card
        }
        return root.walBg
    }
    property color cardBorder: Qt.alpha(root.walFg, 0.09)
    property color chipBg: Qt.alpha(root.walFg, 0.06)
    property color chipBgHover: Qt.alpha(root.walFg, 0.12)
    property color chipBorder: Qt.alpha(root.walFg, 0.08)
    property color accentSoft: surface(root.walAccent, 0.18)
}