#!/bin/sh
# The popups: one at a time on the island, several in a corner, with fake notifications. Needs Quickshell, not a compositor.
set -eu

QS=${1:-qs}
REPO_DIR=$(cd -- "$(dirname "$0")/.." && pwd)
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT INT TERM
mkdir -p "$TMP/.config"
cp -R "$REPO_DIR/home/.config/ringo-shell" "$TMP/.config/"

cat >"$TMP/.config/ringo-shell/notifications-test.qml" <<'EOF'
import Quickshell
import QtQuick

ShellRoot {
  id: root
  component Note: QtObject {
    property string appName: "test"; property string summary; property string body: ""; property string appIcon: ""
    property var actions: []; property int urgency: 1; property bool tracked: true
    signal closed(int reason)
  }
  Component { id: note; Note {} }
  NotificationModule { id: m; visible: false; displayTime: 300 }
  property var fails: []
  function check(name: string, want: string): void {
    const got = m.popups.map(e => e.summary).join(" ") + " | " + m.queue.map(e => e.summary).join(" ")
    if (got !== want) fails.push(`${name}: got "${got}", want "${want}"`)
  }
  function send(name: string, urgency: int): var { const n = note.createObject(root, { summary: name, urgency: urgency }); m.enqueue(n); return n }
  property var c
  property int step: 0
  readonly property var steps: [
    () => {
      for (const n of ["a", "b", "c"]) send(n, 1)
      check("the island holds one", "a | b c")
      if (!m.active) fails.push("the island is not busy")
      m.flash("key", "")
      check("a key's answer comes first", "key | a b c")
      m.endFlash()
      check("what it covered comes back", "a | b c")
    },
    () => {
      check("then the next", "b | c")
      m.held = true
    },
    () => {
      check("the pointer on it holds it", "b | c")
      m.held = false
    },
    () => {
      check("and lets it go", "c | ")
      m.clearAll()
      Config.s.notificationPosition = "top-right"
      Config.s.notificationCount = 2
      send("x", 2); c = send("y", 1); send("z", 1)
      check("a corner holds more", "x y | z")
      if (m.active) fails.push("a corner popup makes the island busy")
      c.summary = "y2"
    },
    () => {
      check("the critical one stays, the others take turns", "x z | ")
      if (!m.notifications.some(e => e.summary === "y2")) fails.push("a changed notification keeps its old text")
      send("w", 1); send("v", 1)
      Config.s.notificationCount = 3
      check("more room shows more", "x z w | v")
      m.dismiss(m.popups[0]._id)
      check("dismissed", "z w v | ")
      Config.s.notificationPosition = "nonsense"
      check("an unknown place is the island", "z | w v")
      m.clearAll()
      Notifier.dndEnabled = true
      send("quiet", 1); send("loud", 2)
      check("quiet mode lets the critical one through", "loud | ")
      if (m.notifications.length !== 2) fails.push("the history missed one")
      console.log(fails.length ? "FAIL " + fails.join("\nFAIL ") : "notifications: ok")
      Qt.exit(fails.length ? 1 : 0)
    }
  ]
  Timer { interval: 400; running: true; repeat: true; triggeredOnStart: true; onTriggered: root.steps[root.step++]() }
}
EOF
export HOME="$TMP" XDG_STATE_HOME="$TMP/state" QT_QPA_PLATFORM="${QT_QPA_PLATFORM:-offscreen}"
status=0
timeout 30 "$QS" -p "$TMP/.config/ringo-shell/notifications-test.qml" >"$TMP/log" 2>&1 || status=$?
grep -oE 'FAIL .*|notifications: ok' "$TMP/log" || cat "$TMP/log"
exit "$status"
