// niri.js: settings to niri config, and `niri msg outputs` to what the Display page edits.
const assert = require("node:assert")
const fs = require("node:fs")
const vm = require("node:vm")
const dir = __dirname + "/../home/.config/ringo-shell/"
const niri = vm.createContext({})
vm.runInContext(fs.readFileSync(dir + "niri.js", "utf8").replace(".pragma library", ""), niri)

// the defaults, from Config.qml itself
const s = {}
for (const [, key, value] of fs.readFileSync(dir + "Config.qml", "utf8").matchAll(/^ {4}property \w+ (\w+): ("[^"]*"|-?[\d.]+|true|false)/gm))
    s[key] = JSON.parse(value)
const config = (changes = {}, extra = {}) => niri.config({ ...s, ...changes }, changes, { accent: "#abcdef", ...extra })

// nothing changed: nothing overridden
assert.equal(config(), "input {\n    focus-follows-mouse\n}\n")
assert.equal(config({ focusFollowsMouse: false }), "\n")

const all = config({ ...s, borderWidth: 2, defaultTerminal: "kitty" }, {
    appOpacity: { "org.gnome.x": 80 },
    outputs: { "DP-1": { on: true, mode: "1920x1080@60.000", scale: 1.5, transform: "90", x: -1080, y: 0, vrr: true }, "DP-2": { on: false } }
})
let depth = 0
for (const line of all.split("\n")) {
    depth += (line.match(/\{/g) ?? []).length - (line.match(/\}/g) ?? []).length
    assert(depth >= 0, line)
}
assert.equal(depth, 0)
assert(!/undefined|null|NaN/.test(all), all)
assert.equal(all.match(/^(input|layout|cursor|binds) /gm).length, 4) // niri refuses a second one
assert(all.includes('active-color "#abcdef"') && all.includes("position x=-1080 y=0") && all.includes('output "DP-2" {\n    off\n}'))
assert(all.includes('app-id="^org\\\\.gnome\\\\.x$"'))
// quotes cannot leave the string
assert(config({ kbOptions: 'a" } evil "' }).includes('options "a\\" } evil \\""'))

const [o] = niri.outputs(JSON.stringify({ "DP-1": {
    name: "DP-1", make: "LG", model: "Unknown", modes: [{ width: 2560, height: 1440, refresh_rate: 59951, is_preferred: true }],
    current_mode: 0, vrr_supported: false, vrr_enabled: false, logical: { x: 0, y: 0, width: 1440, height: 2560, scale: 1, transform: "Flipped90" }
} }))
assert.equal(o.mode, "2560x1440@59.951")
assert.equal(o.transform, "flipped-90")
assert.equal(o.label, "LG")
const right = niri.place({ ...o, x: 5, y: 5 }, { ...o, scale: 2 }, "right")
assert.deepEqual([right.x, right.y], [720, 0])
assert.deepEqual(JSON.parse(JSON.stringify(niri.outputCommands({ ...o, on: false }))), [["DP-1", "off"]])
console.log("niri settings: ok")
