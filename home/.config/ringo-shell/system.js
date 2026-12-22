.pragma library

function rate(bytes) {
    if (bytes < 1024) return Math.round(bytes) + " B/s"
    if (bytes < 1048576) return (bytes / 1024).toFixed(1) + " KB/s"
    return (bytes / 1048576).toFixed(1) + " MB/s"
}

function uptime(seconds) {
    const d = Math.floor(seconds / 86400), h = Math.floor(seconds / 3600) % 24, m = Math.floor(seconds / 60) % 60
    return d > 0 ? `${d}d ${h}h` : h > 0 ? `${h}h ${m}m` : `${m}m`
}

// Bytes so far on `ifaces`, from /proc/net/dev.
function traffic(text, ifaces) {
    const sum = { rx: 0, tx: 0 }
    for (const line of text.split("\n")) {
        const [name, counters] = line.split(":")
        if (!counters || !ifaces.includes(name.trim())) continue
        const f = counters.trim().split(/\s+/)
        sum.rx += Number(f[0])
        sum.tx += Number(f[8])
    }
    return sum
}

// Jiffies so far, from /proc/stat: user nice system idle iowait irq softirq steal
function cpu(text) {
    const f = text.split("\n", 1)[0].trim().split(/\s+/).slice(1, 9).map(Number)
    return { total: f.reduce((a, b) => a + b, 0), idle: f[3] + f[4] }
}

function cpuPercent(before, now) {
    const total = now.total - before.total
    return total > 0 ? percent(1 - Math.max(0, now.idle - before.idle) / total) : 0
}

function ramPercent(meminfo) {
    const kb = key => Number(meminfo.match(new RegExp("^" + key + ":\\s+(\\d+)", "m"))?.[1] ?? 0)
    return kb("MemTotal") > 0 ? percent(1 - kb("MemAvailable") / kb("MemTotal")) : 0
}

function percent(fraction) { return Math.max(0, Math.min(100, Math.round(fraction * 100))) }

// The address to show: the default route's, else the first one that is up.
// route: /proc/net/route, links: parsed `ip -j addr`
function network(route, links) {
    const ip4 = link => link?.addr_info.find(a => a.family === "inet")?.local
    const up = links.filter(l => l.flags.includes("UP") && !l.flags.includes("LOOPBACK"))
    const name = route.split("\n").slice(1).map(l => l.split("\t")).find(f => f[1] === "00000000")?.[0]
    const shown = links.find(l => l.ifname === name && ip4(l)) ?? up.find(ip4)
    return {
        iface: name ?? shown?.ifname ?? "unknown",
        ip: ip4(shown) ?? "unknown",
        vpn: up.some(l => /^(tun|wg)|proton/.test(l.ifname))
    }
}
