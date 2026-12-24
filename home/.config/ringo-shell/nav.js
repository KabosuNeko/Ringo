.pragma library

// The pages of Settings; `words` is what else the launcher finds them by, and shows.
const pages = [
  { id: "network", icon: "󰖩", name: "Network", group: "Connections",
    words: "Wi-Fi, internet, ethernet, VPN, DNS" },
  { id: "bluetooth", icon: "󰂯", name: "Bluetooth", group: "Connections",
    words: "headphones, pairing" },
  { id: "audio", icon: "󰕾", name: "Audio", group: "Devices",
    words: "sound, volume, speaker, microphone" },
  { id: "display", icon: "󰍹", name: "Display", group: "Devices",
    words: "screen, monitor, resolution, scale, brightness, night light" },
  { id: "input", icon: "󰌌", name: "Input", group: "Devices",
    words: "keyboard, mouse, touchpad, layout" },
  { id: "power", icon: "󰂄", name: "Power", group: "Devices",
    words: "battery, idle, sleep, lock screen, charge limit" },
  { id: "appearance", icon: "󰏘", name: "Appearance", group: "Desktop",
    words: "theme, wallpaper, accent, colors, fonts" },
  { id: "bar", icon: "󰍜", name: "Bar", group: "Desktop",
    words: "clock, weather, island" },
  { id: "panels", icon: "󰨇", name: "Panels", group: "Desktop",
    words: "launcher, clipboard, web search" },
  { id: "windows", icon: "󰕰", name: "Windows", group: "Desktop",
    words: "gaps, border, corners, shadows" },
  { id: "notifications", icon: "󰂚", name: "Notifications", group: "Desktop",
    words: "quiet mode, do not disturb, toast" },
  { id: "apps", icon: "󰀻", name: "Apps", group: "Apps",
    words: "default apps, startup, autostart" },
  { id: "capture", icon: "󰄀", name: "Capture", group: "Apps",
    words: "screenshot, recording" },
  { id: "account", icon: "󰀄", name: "Account", group: "System",
    words: "user, picture, avatar, full name" },
  { id: "updates", icon: "󰚰", name: "Updates", group: "System",
    words: "packages, upgrade" },
  { id: "system", icon: "󰌢", name: "System", group: "System",
    words: "about, time zone, computer name, hostname, cleanup, backup" }
]

// The pages a search means: every word typed starts the name or one of the words, "wifi" as well as "wi-fi".
function findPages(query) {
  const typed = query.trim().toLowerCase().split(/\s+/)
  if (typed.join("").length < 3) return []
  return pages.filter(p => {
    const words = (p.name + " " + p.words).toLowerCase().split(/[\s,]+/)
    return typed.every(t => words.some(w => w.startsWith(t) || w.replace("-", "").startsWith(t)))
  })
}

// Launcher rows with the pages of Settings put in: after the apps and sites whose name has the text and the tools whose
// name starts with it, before the rest.
function withPages(rows, query) {
  const found = findPages(query)
  if (found.length === 0) return rows
  const plain = text => text.trim().toLowerCase().replace(/-/g, "")
  const at = r => plain(r.name).indexOf(plain(query))
  const named = r => r.entry || r.web ? at(r) >= 0 : !r.file && at(r) === 0
  return [...rows.filter(named),
    ...found.map(p => ({ name: "Settings: " + p.name, comment: p.words, glyph: p.icon, page: p.id })),
    ...rows.filter(r => !named(r))]
}

// Keyboard model of the control center and Settings. With the panel itself focused, Up/Down pick a page and
// Right, Tab or Enter go into it; inside, Up/Down/Tab walk its controls (a control keeps the keys it uses,
// e.g. a slider its Left/Right) and Left or Esc come back to the pages.
// `page` is the page's Loader: going in starts after it, so the header's buttons come last. Returns whether the key was used.
function key(key, mods, panel, page, focused, step, close) {
  const inside = !panel.activeFocus
  const back = key === Qt.Key_Backtab || (key === Qt.Key_Tab && (mods & Qt.ShiftModifier))
  if (key === Qt.Key_Escape) inside ? panel.forceActiveFocus() : close()
  else if (!inside && (key === Qt.Key_Up || key === Qt.Key_Down)) step(key === Qt.Key_Up ? -1 : 1)
  else if (!inside && [Qt.Key_Right, Qt.Key_Tab, Qt.Key_Return, Qt.Key_Enter].includes(key)) walk(page, true)
  else if (inside && key === Qt.Key_Left) panel.forceActiveFocus()
  else if (inside && [Qt.Key_Up, Qt.Key_Down, Qt.Key_Tab, Qt.Key_Backtab].includes(key))
    walk(focused, key === Qt.Key_Down || (key === Qt.Key_Tab && !back))
  else return false
  return true
}

function walk(from, forward) {
  const next = from.nextItemInFocusChain(forward)
  if (next && next !== from) next.forceActiveFocus()
}
