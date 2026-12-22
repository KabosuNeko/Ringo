.pragma library

// The popup queue and the history: arrays of entries { _id, critical, ... }, oldest first.

// Critical ones go before the others, in the order they came. When the queue is too
// long the oldest ordinary one goes.
function enqueue(queue, entry, max) {
    const at = entry.critical ? queue.findIndex(e => !e.critical) : -1
    const next = at < 0 ? [...queue, entry] : [...queue.slice(0, at), entry, ...queue.slice(at)]
    while (next.length > max) next.splice(oldest(next), 1)
    return next
}

// which one makes room: the oldest that is not critical, else the oldest
function oldest(list) { return Math.max(0, list.findIndex(e => !e.critical)) }

// the list with one entry's fields changed, as a new object so that bindings notice
function update(list, id, fields) {
    return list.map(e => e._id === id ? Object.assign({}, e, fields) : e)
}

function title(summary, count) { return count > 1 ? summary + " (" + count + ")" : summary }

// "22:00" to "07:00" runs past midnight; the same time twice is never
function withinHours(from, to, date) {
    const minutes = t => { const [h, m] = t.split(":").map(Number); return h * 60 + m }
    const a = minutes(from), b = minutes(to), now = date.getHours() * 60 + date.getMinutes()
    return a <= b ? now >= a && now < b : now >= a || now < b
}
