// Ranking checks for the launcher's fuzzy search: node scripts/test-fuzzy.js
const assert = require("node:assert")
const fs = require("node:fs")
const path = require("node:path")

const source = fs.readFileSync(path.join(__dirname, "../home/.config/ringo-shell/fuzzy.js"), "utf8")
const { score, filterAndSort } = new Function(source.replace(/^\.pragma library/, "") + "\nreturn { score, filterAndSort }")()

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
assert.deepEqual(names(apps, "", "Internet"), ["Firefox"])
assert.deepEqual(names([...apps, media], "", "Dev"), ["gitk"])
assert.deepEqual(names([...apps, media], "", "Media"), ["mpv"])
