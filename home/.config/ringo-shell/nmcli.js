.pragma library

// Parsing `nmcli -t` (terse) output, where ':' separates fields and nmcli escapes a ':' or '\' in a value with '\'.

// One terse line, e.g. "Cafe\: 5G:uuid:802-11-wireless:yes" -> ["Cafe: 5G", "uuid", "802-11-wireless", "yes"]
function nmFields(line) {
  const out = [""]
  for (let i = 0; i < line.length; i++) {
    const c = line[i]
    if (c === "\\" && i + 1 < line.length) out[out.length - 1] += line[++i]
    else if (c === ":") out.push("")
    else out[out.length - 1] += c
  }
  return out
}

// `nmcli -t -f ... device show` or `connection show <id>`: "key:value" lines as an object, keys without their [n]
// index, repeated values joined with ", ", empty and "--" values left out
function nmKeys(block) {
  const o = {}
  for (const line of block.split("\n")) {
    const i = line.indexOf(":")
    if (i < 0) continue
    const key = line.slice(0, i).replace(/\[\d+\]$/, ""), value = line.slice(i + 1).replace(/\\(.)/g, "$1")
    if (value === "" || value === "--") continue
    o[key] = o[key] ? o[key] + ", " + value : value
  }
  return o
}

// `device show` for every device: one object each
function nmDevices(text) { return text.split(/\n\s*\n/).map(nmKeys).filter(o => o["GENERAL.DEVICE"]) }

// what a user types, checked before it reaches nmcli
// shortcut: IPv4 only, upgrade when someone needs IPv6 DNS or addresses
function ipv4(s) {
  const m = /^(\d{1,3})\.(\d{1,3})\.(\d{1,3})\.(\d{1,3})$/.exec(s)
  return m !== null && m.slice(1).every(n => Number(n) <= 255)
}
function cidr(s) {
  const p = s.split("/")
  return p.length === 2 && ipv4(p[0]) && /^\d{1,2}$/.test(p[1]) && Number(p[1]) <= 32
}
// "1.1.1.1, 8.8.8.8" or "1.1.1.1 8.8.8.8" -> ["1.1.1.1", "8.8.8.8"]; null when empty or any part is not IPv4
function dnsList(text) {
  const l = text.split(/[\s,]+/).filter(x => x !== "")
  return l.length > 0 && l.every(ipv4) ? l : null
}

// A Wi-Fi network as a QR code's text: phones join it when they scan it. \ ; , : " in names and keys are escaped
function wifiQr(ssid, psk) {
  const esc = s => s.replace(/([\\;,:"])/g, "\\$1")
  return psk === "" ? "WIFI:T:nopass;S:" + esc(ssid) + ";;" : "WIFI:T:WPA;S:" + esc(ssid) + ";P:" + esc(psk) + ";;"
}
