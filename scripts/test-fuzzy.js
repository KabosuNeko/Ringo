// Ranking checks for the launcher's fuzzy search: node scripts/test-fuzzy.js
const assert = require("node:assert")
const fs = require("node:fs")
const path = require("node:path")

const source = fs.readFileSync(path.join(__dirname, "../home/.config/ringo-shell/fuzzy.js"), "utf8")
const { score, filterAndSort, touch } = new Function(source.replace(/^\.pragma library/, "") + "\nreturn { score, filterAndSort, touch }")()

const app = (name, comment = "", categories = []) => ({ name, comment, entry: { categories } })
const names = (items, query, category = "All") => filterAndSort(items, query, category).map(i => i.name)

assert.equal(score("firefox", "Firefox"), 1000)
assert.equal(score("fire", "Firefox"), 593)
assert.equal(score("zz", "Firefox"), 0)
assert.equal(score("vsc", "Visual Studio Code"), 80 + 20 + 20 + 45 - 15)
// "İ" lowercases to two code units: the word boundary must still be read at the right index
assert.equal(score("s", "İnk Sc"), 20 + 45 - 6)

const apps = [app("Wildfire"), app("Files", "Browse the file system"), app("Firefox", "Web browser", ["Network"]),
              app("Thunar", "File manager"), app("gitk", "", ["Development"])]
const media = app("mpv", "Media player", ["AudioVideo"])
assert.deepEqual(names(apps, "fire"), ["Firefox", "Wildfire"])
assert.deepEqual(names(apps, " file "), ["Files", "Thunar"])
assert.deepEqual(names(apps, ""), ["Files", "Firefox", "gitk", "Thunar", "Wildfire"])

// often and lately used comes first, but does not turn a poor match into a better one than a prefix
const now = Date.now() / 1000, keyed = apps.map(a => ({ ...a, key: a.name }))
const used = { Wildfire: touch(touch(undefined, now), now), Thunar: [2, now - 40 * 24 * 3600] }
assert.deepEqual(filterAndSort(keyed, "", "All", used).map(i => i.name), ["Wildfire", "Thunar", "Files", "Firefox", "gitk"])
assert.equal(filterAndSort(keyed, "fire", "All", used)[0].name, "Firefox")
assert.equal(used.Wildfire[0], 2)
assert.deepEqual(names(apps, "", "Internet"), ["Firefox"])
assert.deepEqual(names([...apps, media], "", "Dev"), ["gitk"])
assert.deepEqual(names([...apps, media], "", "Media"), ["mpv"])
