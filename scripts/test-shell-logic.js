// The shell's logic that needs no Quickshell: node scripts/test-shell-logic.js
const assert = require("node:assert")
const fs = require("node:fs")
const path = require("node:path")

const load = (file, ...names) => new Function(
  fs.readFileSync(path.join(__dirname, "../home/.config/ringo-shell", file), "utf8").replace(/^\.pragma library/, "")
  + `\nreturn { ${names.join(", ")} }`)()

const { parse, edit } = load("jsonc.js", "parse", "edit")
const text = '{\n  // "a": 0,\n  "a": 1, /* b */\n  "url": "http://x/*y*/,}",\n}\n'
assert.deepEqual(parse(text), { a: 1, url: "http://x/*y*/,}" })
assert.throws(() => parse('{ "a" 1 }'))
assert.equal(edit(text, { a: 2 }), text.replace('"a": 1', '"a": 2'))
// a new key after a trailing comma, after a comment, in an empty object and after a comment holding a brace
for (const t of [text, '{\n  "a": 1 // one\n}\n', "{}", "{\n}\n", '{ "a": 1 }\n// }\n'])
  assert.deepEqual(parse(edit(t, { b: 'x, "y"', c: 2 })), { ...parse(t), b: 'x, "y"', c: 2 }, t)
assert.match(edit('{\n  "a": 1 // one\n}\n', { b: 2 }), /"a": 1, \/\/ one\n/)
assert.equal(edit("", { a: 1 }), null)
// a comment between a value and its comma, and a key that is only in a block comment
assert.equal(edit('{\n  "a": 1 // x, y\n}\n', { a: 2 }), '{\n  "a": 2 // x, y\n}\n')
assert.equal(edit('{\n  "a": 1 /* x, y */,\n  "b": 3\n}\n', { a: 2 }), '{\n  "a": 2 /* x, y */,\n  "b": 3\n}\n')
assert.deepEqual(parse(edit('{\n  /*\n  "a": 1,\n  */\n  "b": 3\n}\n', { a: 2 })), { a: 2, b: 3 })
assert.deepEqual(parse(edit('{\n  "a": 1,\n  "a": "x, }",\n  "b": 3 }', { a: 22, b: 4 })), { a: 22, b: 4 })

// Settings pages in the launcher: found by everyday words, under the apps of that name and over looser matches
const { pages, findPages, withPages } = load("nav.js", "pages", "findPages", "withPages")
for (const [query, id] of [["wifi", "network"], ["Wi-Fi", "network"], ["vpn", "network"], ["audio", "audio"], ["volume", "audio"], ["bluetooth", "bluetooth"],
  ["night light", "display"], ["keyb", "input"], ["wallpaper", "appearance"], ["time zone", "system"]])
  assert.deepEqual(findPages(query).map(p => p.id), [id], query)
for (const page of pages) assert.ok(findPages(page.name).includes(page), page.name)
assert.deepEqual(findPages("wi"), [])
const player = { name: "PulseAudio Volume Control", entry: {} }, loose = { name: "Bulk Rename", entry: {} }, tool = { name: "Download audio" }
assert.deepEqual(withPages([tool, loose, player], "audio").map(r => r.name), [player.name, "Settings: Audio", tool.name, loose.name])
const analyzer = { name: "Wi-Fi Analyzer", entry: {} }, opacity = { name: "Window opacity 90%" }, file = { name: "window.txt", file: "/x" }
assert.equal(withPages([analyzer], "wifi")[0], analyzer)
assert.deepEqual(withPages([file, opacity], "window").map(r => r.name), [opacity.name, "Settings: Windows", file.name])
assert.deepEqual(withPages([tool, loose], "bulk"), [tool, loose])

const N = load("notifications.js", "enqueue", "oldest", "update", "title", "withinHours")
const entry = (_id, critical = false) => ({ _id, critical })
const fill = (entries, max) => entries.reduce((q, e) => N.enqueue(q, e, max), []).map(e => e._id)
assert.deepEqual(fill([entry(1), entry(2), entry(3)], 2), [2, 3])
assert.deepEqual(fill([entry(1), entry(2), entry(3, true), entry(4, true), entry(5)], 9), [3, 4, 1, 2, 5])
assert.deepEqual(fill([entry(1, true), ...Array.from({ length: 50 }, (_, i) => entry(i + 2))], 3), [1, 50, 51])
assert.deepEqual(fill([entry(1, true), entry(2, true), entry(3, true)], 2), [2, 3])
assert.equal(N.oldest([entry(1, true), entry(2)]), 1)
const list = [entry(1), entry(2)], changed = N.update(list, 2, { body: "90%" })
assert.equal(changed[1].body, "90%")
assert.ok(changed[0] === list[0] && changed[1] !== list[1])
assert.equal(N.title("Mail", 1), "Mail")
assert.equal(N.title("Mail", 3), "Mail (3)")

const at = (h, m = 0) => new Date(2026, 0, 1, h, m)
assert.ok(N.withinHours("22:00", "07:00", at(23)) && N.withinHours("22:00", "07:00", at(6, 59)))
assert.ok(!N.withinHours("22:00", "07:00", at(7)) && !N.withinHours("22:00", "07:00", at(21, 59)))
assert.ok(N.withinHours("12:00", "13:00", at(12)) && !N.withinHours("12:00", "13:00", at(13)))
assert.ok(!N.withinHours("08:00", "08:00", at(8)))

const shell = path.join(__dirname, "../home/.config/ringo-shell")
const qml = file => fs.readFileSync(path.join(shell, file), "utf8")

// only Config.set() reaches config.jsonc and niri: a plain assignment is gone at the next start
for (const file of fs.readdirSync(path.join(shell, "settings")))
  assert.doesNotMatch(qml("settings/" + file), /\bs\.\w+ = /, file)

// text from other programs is never markup: a copied <b> has to show, an <img> must not be fetched
for (const [file, text] of [
  ["settings/T.qml", "property int size: 0"], ["Cliphist.qml", "text: modelData.label"],
  ["AppLauncher.qml", "text: modelData.name"], ["AppLauncher.qml", "text: modelData.comment"], ["AppLauncher.qml", "root.specialAction?.title"],
  ["MediaPlayer.qml", "text: Media.track"], ["MediaPlayer.qml", "text: Media.artist"], ["LockScreen.qml", "text: Media.artist"],
  ["NotificationActions.qml", "modelData.text"], ["NotificationPopup.qml", "root.notif?.summary"], ["NotificationHistory.qml", "modelData.summary"], ["TrayModule.qml", "text: root.hoveredTitle"],
  ["CcButtons.qml", "text: tile.detail"],
  ["PolkitPrompt.qml", "root.flow.message"], ["PolkitPrompt.qml", "root.flow.supplementaryMessage"], ["WallpaperSwitcher.qml", "text: fileBaseName"],
  ["WeatherPopup.qml", "text: WeatherController.condition"], ["WeatherPopup.qml", "text: WeatherController.sunrise"], ["WeatherPopup.qml", "text: WeatherController.sunset"]]) {
  const at = qml(file).indexOf(text)
  assert.ok(at >= 0, file + ": " + text)
  assert.match(qml(file).slice(at, at + 420).split(/^\s*}$/m)[0], /textFormat: Text\.PlainText/, file + ": " + text)
}

// dimming never brightens a screen that is already darker than the dimmed level
const dim = new Function("brightness", "maximum", "set", "let saved; " + qml("BrightnessController.qml").match(/function dim\(\): void \{([^}]*)\}/)[1])
const dimmed = brightness => { let to; dim(brightness, 1000, v => to = v); return to }
assert.equal(dimmed(800), 100)
assert.equal(dimmed(30), 30)

// the idle steps stay 30 s apart and in order, whichever one is moved
const idleKeys = ["idleDimSeconds", "idleLockSeconds", "idleScreenOffSeconds", "idleSuspendSeconds"]
const setIdle = new Function("key", "seconds", "values", "writeConfigKeys", qml("Config.qml").match(/function setIdleTimer\(.*?\): void \{\n([^]*?)\n  \}\n/)[1])
const idle = (start, key, seconds) => {
  let to = null
  setIdle(key, seconds, Object.fromEntries(idleKeys.map((k, i) => [k, start[i]])), changes => to = changes)
  return to && idleKeys.map(k => to[k])
}
assert.deepEqual(idle([300, 600, 900, 1800], "dim", 1000), [1000, 1030, 1060, 1800])
assert.deepEqual(idle([300, 600, 900, 1800], "lock", 200), [170, 200, 900, 1800])
assert.deepEqual(idle([300, 600, 900, 0], "off", 100), [40, 70, 100, 0])
assert.deepEqual(idle([300, 600, 900, 1800], "suspend", 60), [300, 600, 900, 930])
assert.deepEqual(idle([300, 600, 900, 1800], "suspend", -5), [300, 600, 900, 0])
assert.deepEqual(idle([300, 600, 900, 1800], "lock", 9e9), [300, 7200, 7230, 7260])
assert.equal(idle([300, 600, 900, 1800], "other", 60), null)

// the scripts Settings runs on files, in a scratch directory
const { execFileSync } = require("node:child_process")
const tmp = fs.mkdtempSync(path.join(require("node:os").tmpdir(), "ringo-"))
try {
  const script = (file, start) => {
    const source = qml(file), at = source.indexOf("`", source.indexOf(start))
    return new Function("return " + source.slice(at, source.indexOf("`", at + 1) + 1))()
  }
  const run = (text, ...args) => execFileSync("sh", ["-c", text, "sh", ...args],
    { env: { PATH: tmp + "/bin:" + process.env.PATH, HOME: tmp, XDG_CONFIG_HOME: tmp } })

  // Hidden belongs to [Desktop Entry]; after the last line it would land in an action's section
  const app = tmp + "/autostart/app.desktop"
  fs.mkdirSync(tmp + "/autostart")
  fs.writeFileSync(app, "[Desktop Entry]\nName=App\n\n[Desktop Action new]\nName=New\n")
  const autostart = script("settings/SetApps.qml", "function set(")
  run(autostart, "app.desktop", "true")
  assert.equal(fs.readFileSync(app, "utf8"), "[Desktop Entry]\nHidden=true\nName=App\n\n[Desktop Action new]\nName=New\n")
  run(autostart, "app.desktop", "false")
  assert.match(fs.readFileSync(app, "utf8"), /^\[Desktop Entry\]\nHidden=false\nName=App\n/)
} finally {
  fs.rmSync(tmp, { recursive: true })
}

console.log("shell logic: ok")
