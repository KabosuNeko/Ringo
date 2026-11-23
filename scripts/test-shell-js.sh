#!/bin/sh
# Headless check for the shell's pure JS helpers: the notification body escaper
# (untrusted input) and the launcher calculator (runs input through Function()).
# Needs Quickshell, not a compositor: CI runs it with QT_QPA_PLATFORM=offscreen.
set -eu

QS=${1:-qs}
REPO_DIR=$(cd -- "$(dirname "$0")/.." && pwd)
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT INT TERM

for f in markup.js calc.js battery.js media.js outputs.js WiredVpnModel.qml; do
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

    eq("nmcli escaped colon", JSON.stringify(wired.splitTerse("work\\:hn:vpn:")), '["work:hn","vpn",""]')
    eq("nmcli escaped backslash", JSON.stringify(wired.splitTerse("a\\\\:b")), '["a\\\\","b"]')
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
    eq("media youtube art", Media.artUrl("", "https://www.youtube.com/watch?v=dQw4w9WgXcQ&t=1"), "https://i.ytimg.com/vi/dQw4w9WgXcQ/hqdefault.jpg")
    eq("media own art wins", Media.artUrl("file:///a.png", "https://youtu.be/x"), "file:///a.png")

    const niri = { outputs: {} }
    eq("output from workspaces", Outputs.focusedOutput('{"WorkspacesChanged":{"workspaces":[{"id":1,"output":"eDP-1","is_focused":false},{"id":2,"output":"HDMI-A-1","is_focused":true}]}}', niri), "HDMI-A-1")
    eq("output follows activation", Outputs.focusedOutput('{"WorkspaceActivated":{"id":1,"focused":true}}', niri), "eDP-1")
    eq("unfocused activation ignored", Outputs.focusedOutput('{"WorkspaceActivated":{"id":2,"focused":false}}', niri), "")
    eq("window events ignored", Outputs.focusedOutput('{"WindowOpenedOrChanged":{"window":{"id":3}}}', niri), "")

    console.log(fails.length ? "JS_FAIL " + fails.join("; ") : "JS_OK")
    Qt.quit()
  }
}
EOF

out=$(HOME="$TMP" timeout 12 "$QS" -p "$TMP/shell.qml" 2>&1) || true
if ! printf '%s\n' "$out" | grep -q 'JS_OK'; then
    printf '%s\n' "$out"
    exit 1
fi
printf 'shell js: ok\n'
