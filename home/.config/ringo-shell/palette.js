.pragma library

// pywal keeps a picture's own tones but leaves the accents too dark for text on the background:
// palette() lifts their lightness and keeps hue and saturation. The same numbers as Loom's palette.js.

function toHsl(c) {
    const max = Math.max(c.r, c.g, c.b), min = Math.min(c.r, c.g, c.b), l = (max + min) / 2
    if (max === min) return { h: 0, s: 0, l: l }
    const d = max - min, s = l > 0.5 ? d / (2 - max - min) : d / (max + min)
    const h = max === c.r ? (c.g - c.b) / d + (c.g < c.b ? 6 : 0) : max === c.g ? (c.b - c.r) / d + 2 : (c.r - c.g) / d + 4
    return { h: h / 6, s: s, l: l }
}

function fromHsl(h, s, l) {
    if (s === 0) return { r: l, g: l, b: l }
    const q = l < 0.5 ? l * (1 + s) : l + s - l * s, p = 2 * l - q
    const f = t => {
        t = (t + 1) % 1
        return t < 1 / 6 ? p + (q - p) * 6 * t : t < 1 / 2 ? q : t < 2 / 3 ? p + (q - p) * (2 / 3 - t) * 6 : p
    }
    return { r: f(h + 1 / 3), g: f(h), b: f(h - 1 / 3) }
}

function hex(c) {
    return "#" + [c.r, c.g, c.b].map(v => Math.round(Math.max(0, Math.min(1, v)) * 255).toString(16).padStart(2, "0")).join("")
}

function rgb(h) { return { r: parseInt(h.slice(1, 3), 16) / 255, g: parseInt(h.slice(3, 5), 16) / 255, b: parseInt(h.slice(5, 7), 16) / 255 } }

// 16 "#rrggbb" in pywal's order: 0 background, 1-6 accents, 7 foreground, 8 dim, 9-14 bright accents, 15 foreground
function palette(wal) {
    const lift = (c, lo, hi) => { const h = toHsl(rgb(c)); return hex(fromHsl(h.h, h.s, Math.min(hi, Math.max(lo, h.l)))) }
    return wal.map((c, i) => i >= 1 && i <= 6 ? lift(c, 0.6, 0.75) : i >= 9 && i <= 14 ? lift(c, 0.7, 0.85) : c.toLowerCase())
}

// pywal's colors.json as every app gets it. A theme's colours stay as its author made them; templates read the accent as {accent}.
// Throws on anything that is not 16 colours.
function scheme(json, wallpaper, themed, accent) {
    const wal = JSON.parse(json)
    const colors = Array.from({ length: 16 }, (_, i) => wal.colors["color" + i])
    if (!colors.every(c => /^#[0-9a-f]{6}$/i.test(c))) throw new Error("not 16 colours")
    wal.wallpaper = wallpaper
    wal.colors = {}
    ;(themed ? colors : palette(colors)).forEach((c, i) => wal.colors["color" + i] = c)
    wal.special.accent = accent || wal.colors.color1
    return wal
}

// Reversal's folder yellows (front, back, fold) and the pale tones of the accent that take their place
function folderShades(accent) {
    const a = toHsl(rgb(accent)), s = Math.min(1, a.s * 1.1 + 0.05)
    return [].concat(...[["#ffc841", 0.8], ["#f5aa1e", 0.7], ["#f08705", 0.6]].map(([yellow, l]) => [yellow, hex(fromHsl(a.h, s, l))]))
}
