.pragma library

// The mark to warn about now (`low`, then `critical`) or 0. `warnedAt` is the last mark
// warned about during this discharge, 101 when none.
function warningMark(level, warnedAt, low = 15, critical = 5) {
    for (const mark of [critical, low])
        if (level <= mark && mark < warnedAt) return mark
    return 0
}

// Nerd-font glyph for the level: a plug while charging, an empty cell for a
// missing or nearly empty battery.
function icon(level, charging, present) {
    if (!present) return "󰂃"
    if (charging) return "󰂄"
    const steps = [[90, "󰁹"], [80, "󰂂"], [60, "󰂀"], [40, "󰁿"], [20, "󰁽"], [10, "󰁻"]]
    for (const [min, glyph] of steps)
        if (level >= min) return glyph
    return "󰂃"
}
