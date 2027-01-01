#!/bin/sh
# Headless check for the shell's pure JS helpers: the notification body escaper
# (untrusted input) and the launcher calculator (runs input through Function()).
# Needs Quickshell, not a compositor: CI runs it with QT_QPA_PLATFORM=offscreen.
set -eu

QS=${1:-qs}
REPO_DIR=$(cd -- "$(dirname "$0")/.." && pwd)
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT INT TERM

for f in markup.js calc.js battery.js media.js outputs.js weather.js system.js nmcli.js palette.js WiredVpnModel.qml; do
    cp "$REPO_DIR/home/.config/ringo-shell/$f" "$TMP/"
done

cat >"$TMP/shell.qml" <<'EOF'
import Quickshell
import QtQuick
import "markup.js" as Markup
import "calc.js" as Calc
import "battery.js" as Battery
import "media.js" as Media
import "outputs.js" as Outputs
import "weather.js" as Weather
import "system.js" as System
import "nmcli.js" as Nm
import "palette.js" as Palette

ShellRoot {
  WiredVpnModel { id: wired }

  Component.onCompleted: {
    const fails = []
    const eq = (name, got, want) => {
      if (got !== want) fails.push(name + ": got " + JSON.stringify(got) + ", want " + JSON.stringify(want))
    }
    const calc = text => { const r = Calc.evaluateMath(text); return r ? r.result : null }

    eq("img is escaped", Markup.notificationBody('<img src="https://x/t.png">'), '&lt;img src="https://x/t.png"&gt;')
    eq("https link", Markup.notificationBody("[docs](https://a.b/c)"), '<a href="https://a.b/c">docs</a>')
    eq("file link stays text", Markup.notificationBody("[x](file:///etc/passwd)"), "[x](file:///etc/passwd)")
    eq("ampersand", Markup.notificationBody("a & b"), "a &amp; b")
    eq("no body", Markup.notificationBody(undefined), "")

    eq("sum", calc("2+3"), "5")
    eq("sin", calc("sin(0)"), "0")
    eq("log is base 10", calc("log(100)"), "2")
    eq("ln is natural", calc("ln(1)"), "0")
    eq("percent of", calc("10% of 50"), "5")
    eq("power", calc("2^10"), "1024")
    eq("code is refused", calc("=alert(1)"), null)
    eq("names are refused", calc("1+constructor"), null)
    // these would evaluate if the character check were gone
    eq("functions are refused", calc("=(()=>42)()"), null)
    eq("other Math calls are refused", calc("=Math.max(1,9)"), null)

    eq("nmcli escaped colon", JSON.stringify(Nm.nmFields("work\\:hn:vpn:")), '["work:hn","vpn",""]')
    eq("nmcli escaped backslash", JSON.stringify(Nm.nmFields("a\\\\:b")), '["a\\\\","b"]')
    wired.parseNetworkConnections("work\\:hn:vpn:wg0\nhome:802-11-wireless:\n")
    eq("vpn name keeps its colon", wired.vpnConnections.length === 1 && wired.vpnConnections[0].name, "work:hn")

    eq("battery 15% first", Battery.warningMark(14, 101), 15)
    eq("battery 15% once", Battery.warningMark(13, 15), 0)
    eq("battery then 5%", Battery.warningMark(5, 15), 5)
    eq("battery straight to 5%", Battery.warningMark(3, 101), 5)
    eq("battery 5% once", Battery.warningMark(2, 5), 0)
    eq("battery fine", Battery.warningMark(60, 101), 0)
    eq("battery icon full", Battery.icon(95, false, true), "󰁹")
    eq("battery icon low", Battery.icon(15, false, true), "󰁻")
    eq("battery icon charging", Battery.icon(15, true, true), "󰂄")
    eq("battery icon none", Battery.icon(80, false, false), "󰂃")

    const playing = { isPlaying: true, paused: false }
    const pausedA = { isPlaying: false, paused: true }
    const pausedB = { isPlaying: false, paused: true }
    const stopped = { isPlaying: false, paused: false }
    eq("media prefers playing", Media.pickPlayer([pausedA, playing], pausedA), playing)
    eq("media keeps the last paused", Media.pickPlayer([pausedA, pausedB], pausedB), pausedB)
    eq("media any paused", Media.pickPlayer([stopped, pausedA], null), pausedA)
    eq("media none", Media.pickPlayer([], null), null)
    eq("media the chosen one before the playing", Media.pickPlayer([playing, pausedA], playing, pausedA), pausedA)
    eq("media a chosen one that stopped or left", [Media.pickPlayer([playing, stopped], null, stopped), Media.pickPlayer([playing], null, pausedA)].every(p => p === playing), true)
    eq("media youtube art", Media.artUrl("", "https://www.youtube.com/watch?v=dQw4w9WgXcQ&t=1"), "https://i.ytimg.com/vi/dQw4w9WgXcQ/hqdefault.jpg")
    eq("media own art wins", Media.artUrl("file:///a.png", "https://youtu.be/x"), "file:///a.png")

    const niri = { outputs: {} }
    eq("output from workspaces", Outputs.focusedOutput('{"WorkspacesChanged":{"workspaces":[{"id":1,"output":"eDP-1","is_focused":false},{"id":2,"output":"HDMI-A-1","is_focused":true}]}}', niri), "HDMI-A-1")
    eq("output follows activation", Outputs.focusedOutput('{"WorkspaceActivated":{"id":1,"focused":true}}', niri), "eDP-1")
    eq("unfocused activation ignored", Outputs.focusedOutput('{"WorkspaceActivated":{"id":2,"focused":false}}', niri), "")
    eq("window events ignored", Outputs.focusedOutput('{"WindowOpenedOrChanged":{"window":{"id":3}}}', niri), "")

    const day = code => ({ date: "2026-01-01", maxtempC: "33", maxtempF: "91", mintempC: "25", mintempF: "77",
                           hourly: [0, 0, 0, 0, { weatherCode: code }] })
    const wttr = JSON.stringify({ current_condition: [{ temp_C: "30", temp_F: "86", windspeedKmph: "16", windspeedMiles: "10", weatherCode: "302" }],
                                  weather: [day("113"), day("389"), day("113"), day("113")],
                                  nearest_area: [{ latitude: "10.750", longitude: "106.667" }] })
    eq("weather metric", Weather.parse(wttr, "metric").temp, 30)
    eq("weather imperial", Weather.parse(wttr, "imperial").forecast[0].maxTemp, 91)
    eq("wind metric", Weather.parse(wttr, "metric").windSpeed + Weather.parse(wttr, "metric").windUnit, "16km/h")
    eq("wind imperial", Weather.parse(wttr, "imperial").windSpeed + Weather.parse(wttr, "imperial").windUnit, "10mph")
    eq("weather three days", Weather.parse(wttr, "metric").forecast.length, 3)
    eq("weather place", Weather.parse(wttr, "metric").longitude, 106.667)
    eq("weather rain icon", Weather.parse(wttr, "metric").iconColor, "#4a9de8")
    eq("weather error page", Weather.parse("Sorry, we are over quota", "metric"), null)
    eq("weather other json", Weather.parse("{}", "metric"), null)

    // what Loom's palette.js makes of the same colours
    const wal = "#161009 #4F5532 #3D4944 #495651 #55676A #616960 #6A7B86 #c4c3c1 #6c6359 #4F5532 #3D4944 #495651 #55676A #F1F2FF #808080 #c4c3c1".split(" ")
    const json = colors => JSON.stringify({ wallpaper: "None", special: { background: colors[0] }, colors: Object.assign({}, ...colors.map((c, i) => ({ ["color" + i]: c }))) })
    const scheme = (...args) => Palette.scheme(json(wal), "/a.png", ...args)
    eq("lifted palette", Object.values(scheme(false, "").colors).join(" "), "#161009 #aab37f #90a29b #91a19b #8ea1a4 #959e94 #8d9ca5 #c4c3c1 #6c6359 #c0c69f #acb9b4 #acb9b4 #aab9bb #b3b8ff #b3b3b3 #c4c3c1")
    eq("the picture is recorded", scheme(false, "").wallpaper, "/a.png")
    eq("accent from the palette", scheme(false, "").special.accent, "#aab37f")
    eq("own accent", scheme(false, "#ABCDEF").special.accent, "#ABCDEF")
    eq("a theme keeps its colours", Object.values(scheme(true, "").colors).join(" "), wal.join(" "))
    eq("folder shades", Palette.folderShades("#c18a74").join(" "), "#ffc841 #e4c2b4 #f5aa1e #d7a38e #f08705 #c98469")
    let refused = false
    try { Palette.scheme(json(wal.slice(1)), "", false, "") } catch (e) { refused = true }
    eq("15 colours are refused", refused, true)

    eq("rate", System.rate(1536), "1.5 KB/s")
    eq("uptime", System.uptime(90061), "1d 1h")
    const dev = "Inter-| Receive\n face |bytes\n  eth0: 100 1 0 0 0 0 0 0 40 1\n   wg0: 90 1 0 0 0 0 0 0 30 1\n"
    eq("traffic skips the vpn", JSON.stringify(System.traffic(dev, ["eth0"])), '{"rx":100,"tx":40}')
    const cpu = n => System.cpu("cpu  " + n + " 0 0 " + n + " 0 0 0 0 0 0\ncpu0 1 1 1 1\n")
    eq("cpu", System.cpuPercent(cpu(100), cpu(200)), 50)
    eq("ram", System.ramPercent("MemTotal:  1000 kB\nMemFree: 1 kB\nMemAvailable:  250 kB\n"), 75)
    const link = (ifname, ip, flags) => ({ ifname, flags, addr_info: ip ? [{ family: "inet", local: ip }] : [] })
    const links = [link("lo", "127.0.0.1", ["LOOPBACK", "UP"]), link("eth0", "10.0.0.2", ["UP"]), link("wg0", "10.9.0.2", ["UP"])]
    const route = "Iface\tDestination\teth\nwg0\t00000000\t0\neth0\t0000000A\t0\n"
    eq("default route", JSON.stringify(System.network(route, links)), '{"iface":"wg0","ip":"10.9.0.2","vpn":true}')
    eq("no route", System.network("Iface\n", links.slice(0, 2)).ip, "10.0.0.2")
    eq("offline", System.network("", links.slice(0, 1)).ip, "unknown")

    console.log(fails.length ? "JS_FAIL " + fails.join("; ") : "JS_OK")
    Qt.callLater(Qt.quit) // nothing to quit yet while loading
  }
}
EOF

out=$(HOME="$TMP" timeout 12 "$QS" -p "$TMP/shell.qml" 2>&1) || true
if ! printf '%s\n' "$out" | grep -q 'JS_OK'; then
    printf '%s\n' "$out"
    exit 1
fi

# The launcher itself: Enter acts on what is typed now, and on the address its card shows,
# unless another row was picked or an app has that name.
# The lock: no reload while it is on (it would crash the runtime or open the session), PAM ends it.
mkdir -p "$TMP/bin" "$TMP/.config" "$TMP/.local/bin"
cp -R "$REPO_DIR/home/.config/ringo-shell" "$TMP/.config/ringo-shell"
for f in "$TMP/bin/xdg-open" "$TMP/.local/bin/grab.sh"; do
    printf '#!/bin/sh\necho "$(basename "$0") $*" >>"$HOME/ran"\n' >"$f"
done
printf '#!/bin/sh\nprintf "/home/x/github.com\\0/home/x/b-github.com\\0"\n' >"$TMP/bin/fd"
printf '#!/bin/sh\nexec sleep 20\n' | tee "$TMP/bin/systemd-inhibit" >"$TMP/bin/gdbus"
printf '#!/bin/sh\necho "cliphist $*" >>"$HOME/ran"\n' >"$TMP/bin/cliphist"
chmod +x "$TMP/bin/"* "$TMP/.local/bin/grab.sh"
mkdir -p "$TMP/.local/share/applications"
printf '[Desktop Entry]\nType=Application\nName=Zebra\nExec=true\n' >"$TMP/.local/share/applications/zebra.desktop"
# never the real PAM config: a wrong password counts towards a lockout
printf 'auth required pam_permit.so\n' >"$TMP/permit"
sed -i "s|config: \"system-auth\"|configDirectory: \"$TMP\"; config: \"permit\"|" "$TMP/.config/ringo-shell/LockController.qml"
grep -q 'config: "permit"' "$TMP/.config/ringo-shell/LockController.qml"
cat >"$TMP/.config/ringo-shell/shell.qml" <<'EOF'
import Quickshell
import QtQuick

ShellRoot {
  id: root
  AppLauncher { id: launcher; onSettingsRequested: page => console.log("PAGE", page) }
  Loader { id: brief; active: false; sourceComponent: AppLauncher {} }
  // opened before the apps are read
  Loader { id: early; sourceComponent: AppLauncher { Component.onCompleted: setMode("apps") } }
  function said(when: string): void { console.log(when, launcher.cardHint) }
  Timer {
    interval: 500
    running: true
    onTriggered: {
      console.log("EARLY", early.item.filteredApps.some(a => a.name === "Zebra"))
      early.active = false
      launcher.setSearchText("scan qr")
      launcher.launchSelected()
      launcher.setSearchText("wifi")
      launcher.launchSelected()
      launcher.setSearchText("github.com")
      late.start()
    }
  }
  Timer { id: late; interval: 1000; onTriggered: { console.log("ROWS", launcher.filteredApps.length); launcher.launchSelected()
    said("CARD")
    launcher.moveSelection(1)
    said("ROW")
    launcher.launchSelected()
    launcher.moveSelection(1)
    launcher.launchSelected()
    launcher.moveSelection(1)
    said("AGAIN")
    launcher.launchRow(launcher.filteredApps[0]) // a click
    launcher.filteredApps = [launcher.filteredApps[1]]
    launcher.moveSelection(1) // the only result
    launcher.launchSelected()
    launcher.filteredApps = [{ name: "GitHub.com", key: "app", entry: { command: [], execute: () => console.log("APP") } }]
    said("NAMED")
    launcher.launchSelected()
    launcher.launchCard() // a click on the address
    end.start()
  } }
  // the wipe key: the first press only arms, for two seconds
  Component { id: later; Timer { running: true } }
  // Mod+/ lists what docs/KEYBINDS.md lists, niri's own Alt+Tab too
  KeybindViewer { id: viewer; keybindPath: Quickshell.env("KEYBINDS") }
  NotificationModule { id: notes }
  function flashes(): void {
    Notifier.dndEnabled = true
    notes.popups = [{ _id: 5, critical: true }]
    notes.flash("Clipboard", "again")
    const shown = notes.current.body
    notes.flash("Clipboard", "cleared")
    const next = notes.current.body
    notes.endFlash()
    console.log("FLASH", shown, next, notes.current._id, notes.queue.length, notes.notifications.length)
  }
  function wipes(): void {
    flashes()
    console.log("KEYS", viewer.bindings.length, viewer.bindings.filter(b => b.keys === "Alt+Tab").map(b => b.label + ", " + b.section))
    viewer.moveSelection(-1)
    viewer.searchQuery = "clipboard"
    const typed = viewer.selectedIndex
    viewer.moveSelection(1)
    viewer.activeSection = "System"
    console.log("PICKED", typed, viewer.selectedIndex)
    console.log("WIPE", CliphistModel.wipe(), CliphistModel.wipeArmed, CliphistModel.wipe(), CliphistModel.wipeArmed, CliphistModel.wipe())
    later.createObject(this, { interval: 2300 }).triggered.connect(() => {
      console.log("TOO LATE", CliphistModel.wipeArmed, CliphistModel.wipe())
      Qt.quit()
    })
  }
  Timer { id: end; interval: 500; onTriggered: { console.log("AFTER", LockController.locked, Quickshell.watchFiles); root.wipes() } }
  Component.onCompleted: {
    brief.active = true // closed in the same turn it opened
    brief.active = false
    console.log("URL", WallpaperController.fileUrl("~/a b#c?"), WallpaperController.fileUrl("/x~y/z"), WallpaperController.fileUrl("~"))
    LockController.lock()
    console.log("LOCKED", LockController.locked, Quickshell.watchFiles)
    LockController.tryUnlock("any")
  }
}
EOF
keys=$(sed '/^## Shell Commands/,$d' "$REPO_DIR/docs/KEYBINDS.md" | grep -c '^| `')
out=$(HOME="$TMP" XDG_CONFIG_HOME="$TMP/.config" XDG_STATE_HOME="$TMP/state" XDG_DATA_HOME="$TMP/.local/share" XDG_DATA_DIRS="$TMP/none" PATH="$TMP/bin:$PATH" \
    KEYBINDS="$REPO_DIR/home/.config/niri/keybinds.kdl" timeout 12 "$QS" -p "$TMP/.config/ringo-shell/shell.qml" 2>&1) || true
printf 'cliphist wipe\ngrab.sh qr\nxdg-open http://github.com\nxdg-open http://github.com\nxdg-open /home/x/b-github.com\nxdg-open /home/x/b-github.com\nxdg-open /home/x/github.com\nxdg-open /home/x/github.com\n' | sort >"$TMP/want" # detached, so in any order
if [ "$(sort "$TMP/ran" 2>/dev/null)" != "$(cat "$TMP/want")" ] || ! printf '%s\n' "$out" | grep -q 'ROWS [1-9]'; then
    printf '%s\n' "$out"
    echo "FAIL launcher ran:"
    cat "$TMP/ran"
    exit 1
fi
for want in "KEYS $keys .Switch Window, Windows & layout" 'PICKED 0 0' "URL file://$TMP/a%20b%23c%3F file:///x~y/z file://$TMP$" 'WIPE false true true false false' 'TOO LATE false false' 'FLASH again cleared 5 0 0' 'PAGE network' 'EARLY true' 'CARD Press Enter' 'ROW Click' 'AGAIN Press Enter' 'NAMED Click' ': APP' 'LOCKED true false' 'AFTER false true'; do
    printf '%s\n' "$out" | grep -q "$want" || { printf '%s\n' "$out"; echo "FAIL expected: $want"; exit 1; }
done

! printf '%s\n' "$out" | grep TypeError || { echo "FAIL a panel closed at once still opened"; exit 1; }

# Settings, in a second process: a picture is chosen and removed without a byte of the user's own changing;
# a field that asks for a password applies on Enter only, the others also when left; and with any palette the text
# colours keep 4.5:1 on a panel and a card.
head -c 100000 /dev/urandom >"$TMP/.pfp.png"
cp "$TMP/.pfp.png" "$TMP/pfp.copy"
printf '{\n  "displayPicture": "~/.pfp.png"\n}\n' >"$TMP/.config/ringo-shell/config.jsonc"
printf '#!/bin/sh\necho "$HOME/.pfp.png"\n' >"$TMP/bin/zenity" # the photo itself is picked
printf '#!/bin/sh\nfor out; do :; done\necho small >"${out#png:}"\n' >"$TMP/bin/magick"
printf '#!/bin/sh\nshift\nrm -f "$@"\n' >"$TMP/bin/gio"
chmod +x "$TMP/bin/"*
cat >"$TMP/.config/ringo-shell/settings-test.qml" <<'EOF'
import Quickshell
import QtQuick
import "settings"

ShellRoot {
  id: root
  SetAccount { id: account }
  Window {
    id: win
    visible: true
    property string saved: "old"
    Item { id: elsewhere }
    KeybindViewer { id: viewer }
    Field { id: careful; enterOnly: true; text: win.saved; onAccepted: t => console.log("CAREFUL", t) }
    Field { id: plain; text: "old"; onAccepted: t => console.log("PLAIN", t) }
  }
  function ratio(a: color, b: color): real {
    const [x, y] = [a, b].map(c => [c.r, c.g, c.b].map(v => v <= 0.04045 ? v / 12.92 : ((v + 0.055) / 1.055) ** 2.4))
      .map(c => 0.2126 * c[0] + 0.7152 * c[1] + 0.0722 * c[2])
    return (Math.max(x, y) + 0.05) / (Math.min(x, y) + 0.05)
  }
  function palettes(): void {
    Theme.paletteSettled = false
    const kept = [Theme.walBg, Theme.walFg, Theme.walAccent]
    const named = [["dark", "#1a170d", "#c6c5c2", "#686239"], ["light", "#f4f1e8", "#2a2620", "#d9b45a"], ["flat", "#5a5a5a", "#777777", "#666666"]]
    const all = named.concat(Array.from({ length: 52 }, (_, i) => ["grey" + i * 5, Qt.rgba(i / 51, i / 51, i / 51, 1), Qt.rgba(1 - i / 51, 0.5, i / 51, 1), Qt.rgba(i / 51, 0.4, 0.2, 1)]))
    for (let r = 0; r < 6; r++) for (let g = 0; g < 6; g++) for (let b = 0; b < 6; b++)
      all.push([`rgb${r}${g}${b}`, Qt.rgba(r / 5, g / 5, b / 5, 1), Qt.rgba(g / 5, b / 5, r / 5, 1), Qt.rgba(b / 5, r / 5, g / 5, 1)])
    let worst = ["", 21]
    for (const [name, bg, fg, accent] of all) {
      Theme.walBg = bg; Theme.walFg = fg; Theme.walAccent = accent
      for (const text of ["fg", "fg3", "fg4", "fg5", "accent"])
        for (const back of [Theme.bg, Theme.cardBg]) {
          const got = ratio(Theme[text], Qt.rgba(back.r, back.g, back.b, 1))
          if (got < worst[1]) worst = [name + " " + text, got]
        }
    }
    console.log(worst[1] >= 4.5 ? "CONTRAST" : "FLAT", all.length, worst)
    Theme.walBg = "#161616"; Theme.walFg = "#dadada"; Theme.walAccent = "#a0a0ff"
    console.log("KEPT", Theme.fg, Theme.fg3, Theme.fg4, Theme.accent, Theme.bg.a.toFixed(2), Theme.cardBg.a.toFixed(2))
    ;[Theme.walBg, Theme.walFg, Theme.walAccent] = kept
  }
  function input(field: Item): Item { return Array.from(field.children).find(c => c instanceof TextInput) }
  function fields(): void {
    viewer.forceActiveFocus()
    viewer.searchQuery = "volume" // keybinds search volume
    console.log("TYPES", win.activeFocusItem.text) // Mod+/ opens ready to search
    for (const field of [careful, plain]) {
      input(field).forceActiveFocus()
      console.log("FOCUS", input(field).activeFocus)
      input(field).text = "new"
      elsewhere.forceActiveFocus()
    }
    console.log("LEFT", careful.value, plain.value)
    win.saved = "renamed"
    console.log("FOLLOWS", careful.value)
    input(careful).text = "entered"
    input(careful).accepted()
  }
  Timer {
    interval: 1000; running: true; repeat: true
    property int step: 0
    onTriggered: [
      () => root.palettes(), // slow: a step of its own
      () => { root.fields(); account.removePicture(); account.choosePicture() },
      () => { console.log("CHOSEN", Config.s.displayPicture, account.ownShown); Quickshell.execDetached(["cp", account.ownPicture, Quickshell.env("HOME") + "/chosen"]) },
      () => account.removePicture(),
      () => { console.log("REMOVED", Config.s.displayPicture); Qt.quit() }
    ][step++]()
  }
}
EOF
out=$(HOME="$TMP" XDG_CONFIG_HOME="$TMP/.config" XDG_STATE_HOME="$TMP/state" XDG_DATA_DIRS="$TMP/none" PATH="$TMP/bin:$PATH" \
    timeout 20 "$QS" -p "$TMP/.config/ringo-shell/settings-test.qml" 2>&1) || true
for want in 'CHOSEN .*state/quickshell/ringo-shell/picture.png true' 'REMOVED ~/.pfp.png' \
    'CONTRAST' 'KEPT #dadada #c4c4c4 #9e9e9e #a0a0ff 0.80 0.76' 'TYPES volume' 'FOCUS true' 'PLAIN new' 'LEFT old new' 'FOLLOWS renamed' 'CAREFUL entered'; do
    printf '%s\n' "$out" | grep -q "$want" || { printf '%s\n' "$out"; echo "FAIL expected: $want"; exit 1; }
done
! printf '%s\n' "$out" | grep -q 'CAREFUL new' || { echo "FAIL leaving the field applied it"; exit 1; }
[ "$(cat "$TMP/chosen")" = small ] || { echo "FAIL no picture of Ringo's own"; exit 1; }
[ ! -e "$TMP/state/quickshell/ringo-shell/picture.png" ] || { echo "FAIL the copy outlived Remove"; exit 1; }
[ "$(cksum <"$TMP/.pfp.png")" = "$(cksum <"$TMP/pfp.copy")" ] || { echo "FAIL ~/.pfp.png changed"; exit 1; }
printf 'shell js: ok\n'
