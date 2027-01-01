.pragma library

// Which MPRIS player the media card follows: the one the user chose until it stops, else the one playing, else the last one
// it followed if that is paused, else any paused one, else the first.
// `players` are objects with isPlaying and paused.
function pickPlayer(players, last, chosen) {
    if (chosen && players.includes(chosen) && (chosen.isPlaying || chosen.paused)) return chosen
    for (const p of players) if (p.isPlaying) return p
    if (last && players.indexOf(last) >= 0 && last.paused) return last
    for (const p of players) if (p.paused) return p
    return players.length > 0 ? players[0] : null
}

// Firefox leaves mpris:artUrl empty on YouTube; its thumbnail follows from the
// video id in xesam:url.
function artUrl(artUrl, pageUrl) {
    if (artUrl) return artUrl
    const url = String(pageUrl || "")
    const m = url.match(/youtube\.com\/watch\?(?:.*&)?v=([\w-]+)/) || url.match(/youtu\.be\/([\w-]+)/)
    return m ? "https://i.ytimg.com/vi/" + m[1] + "/hqdefault.jpg" : ""
}
