.pragma library

// 0 = no match; exact > prefix > letters in order, best at word starts and in runs.
function score(pattern, target) {
    if (!pattern) return 100
    if (!target) return 0

    const p = pattern.toLowerCase(), t = target.toLowerCase()
    // lowercasing can change the length ("İ" becomes two code units); read the
    // original casing only while its indexes still line up
    const cased = t.length === target.length ? target : t

    if (t === p) return 1000
    if (t.startsWith(p)) return 600 - Math.min(target.length, 100)

    let total = 0, matched = 0, run = 0, inRun = false
    for (let i = 0; i < t.length && matched < p.length; i++) {
        if (t[i] !== p[matched]) {
            inRun = false
            continue
        }
        total += 20
        if (i === 0) total += 60
        else if (" -_./".includes(cased[i - 1])) total += 45
        else if (isLower(cased[i - 1]) && isUpper(cased[i])) total += 40 // camelCase

        run = inRun ? run + 1 : 0
        total += run * 15
        inRun = true
        matched++
    }
    if (matched < p.length) return 0
    return Math.max(total - Math.min(t.length - p.length, 50), 1) // prefer tighter matches
}

function isLower(c) { return c !== c.toUpperCase() }
function isUpper(c) { return c !== c.toLowerCase() }

// " ide " as a whole word: "audiovideo" contains it
const CATEGORIES = {
    Dev: ["development", "programming", "code", "git", " ide ", "editor"],
    Internet: ["network", "webbrowser", "browser", "chat", "discord", "telegram", "mail"],
    Media: ["audiovideo", "audio", "video", "player", "graphics", "image", "music"],
    System: ["system", "utility", "settings", "terminal", "manager"]
}

function inCategory(item, category) {
    const words = CATEGORIES[category]
    if (!words) return true
    const text = ["", item.name, item.comment, ...(item.entry?.categories ?? []), ""].join(" ").toLowerCase()
    return words.some(w => text.includes(w))
}

// A pick's weight halves every 4 days: an app used daily stays on top, a one-off fades within two weeks.
// uses[key] is [score, last picked in unix seconds].
function weight(use, now) {
    return Array.isArray(use) ? use[0] * Math.pow(2, -Math.max(0, now - use[1]) / (4 * 24 * 3600)) : 0
}
// one recent pick is worth two letters of a match, ten about seven
const USE = 40
function touch(use, now) { return [weight(use, now) + 1, now] }

// items: [{ name, comment, entry, key }], best match first, then the most used, then by name
function filterAndSort(items, query, category, uses = {}) {
    const now = Date.now() / 1000
    const q = query.trim()
    return items.filter(item => inCategory(item, category))
        .map(item => ({
            item,
            score: q ? Math.max(score(q, item.name), Math.floor(score(q, item.comment) / 2)) : 1
        }))
        .filter(m => m.score > 0)
        .map(m => ({ item: m.item, score: m.score + USE * Math.log2(1 + weight(uses[m.item.key], now)) }))
        .sort((a, b) => b.score - a.score || a.item.name.localeCompare(b.item.name))
        .map(m => m.item)
}
