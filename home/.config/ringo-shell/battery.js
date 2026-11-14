.pragma library

// The mark to warn about now (15, then 5) or 0. `warnedAt` is the last mark
// warned about during this discharge, 101 when none.
function warningMark(level, warnedAt) {
    for (const mark of [5, 15])
        if (level <= mark && mark < warnedAt) return mark
    return 0
}
