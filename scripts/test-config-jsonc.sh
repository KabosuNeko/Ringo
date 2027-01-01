#!/bin/sh
# Headless check for the JSONC loader and serialized config writes.
# Needs Quickshell, not a compositor: CI runs it with QT_QPA_PLATFORM=offscreen.
set -eu

QS=${1:-qs}
REPO_DIR=$(cd -- "$(dirname "$0")/.." && pwd)
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT INT TERM

mkdir -p "$TMP/.config/ringo-shell"
cp "$REPO_DIR/home/.config/ringo-shell/Config.qml" "$REPO_DIR/home/.config/ringo-shell/jsonc.js" "$TMP/.config/ringo-shell/"
cat >"$TMP/.config/ringo-shell/qmldir" <<'EOF'
singleton Config 1.0 Config.qml
EOF

cat >"$TMP/.config/ringo-shell/config.jsonc" <<'EOF'
{
  // line comment
  /* block comment */
  // "notificationDisplayTime": 1, (a commented-out key must never be rewritten)
  "displayPicture": "~/.pfp.png",
  "clockFormat": "hh:mm",
  "notificationDisplayTime": 7000,
  "maxNotificationsInStack": 20,
  "osdDuration": 800,
  "avoidDuplicateNotifications": true,
  "idleDimSeconds": 300,
  "idleLockSeconds": 600,
  "idleScreenOffSeconds": 630,
  "idleSuspendSeconds": 660,
}
EOF

cat >"$TMP/.config/ringo-shell/shell.qml" <<'EOF'
import Quickshell
import QtQuick
import "."

ShellRoot {
  Component.onCompleted: console.log("CONFIG_BOOT", Config.s.notificationDisplayTime)
  Timer {
    interval: 4500
    running: true
    onTriggered: {
      console.log("CONFIG_TEST", Config.s.notificationDisplayTime, Config.s.idleLockSeconds)
      Config.set("notificationDisplayTime", 5000)
      second.start()
    }
  }
  Timer {
    id: second
    interval: 200
    onTriggered: {
      Config.setIdleTimer("lock", 700)
      third.start()
    }
  }
  Timer {
    id: third
    interval: 2000
    onTriggered: {
      console.log("CONFIG_WRITE", Config.s.notificationDisplayTime, Config.s.idleLockSeconds)
      Qt.quit()
    }
  }
}
EOF

out=$(HOME="$TMP" timeout 12 "$QS" -p "$TMP/.config/ringo-shell/shell.qml" 2>&1) || {
    printf '%s\n' "$out"
    exit 1
}
printf '%s\n' "$out" | grep -q 'CONFIG_TEST 7000 600'
printf '%s\n' "$out" | grep -q 'CONFIG_WRITE 5000 700'
grep -q '"notificationDisplayTime": 5000' "$TMP/.config/ringo-shell/config.jsonc"
grep -q '"idleLockSeconds": 700' "$TMP/.config/ringo-shell/config.jsonc"
grep -q '// line comment' "$TMP/.config/ringo-shell/config.jsonc"
grep -q '/\* block comment \*/' "$TMP/.config/ringo-shell/config.jsonc"
grep -q '// "notificationDisplayTime": 1, (a commented-out' "$TMP/.config/ringo-shell/config.jsonc"

# A syntax error is reported and the file left alone; the change made meanwhile is
# saved once the file is fixed. Without a file the first change creates it.
CONFIG="$TMP/.config/ringo-shell/config.jsonc"
cat >"$TMP/.config/ringo-shell/shell.qml" <<'EOF'
import Quickshell
import QtQuick
import "."

ShellRoot {
  Component.onCompleted: { Config.set("osdDuration", 900) }
  Timer { interval: 700; running: true; onTriggered: console.log("WAITING", Config.configError) }
  Timer { interval: 3000; running: true; onTriggered: { console.log("END", Config.s.osdDuration, Config.s.notificationDisplayTime, "[" + Config.configError + "]"); Qt.quit() } }
}
EOF
run() { HOME="$TMP" timeout 12 "$QS" -p "$TMP/.config/ringo-shell/shell.qml" >"$TMP/out" 2>&1 || true; }
expect() { grep -q "$1" "$TMP/out" || { cat "$TMP/out"; echo "FAIL expected: $1"; exit 1; }; }

printf '{ "notificationDisplayTime" 7000 }\n' >"$CONFIG"
cp "$CONFIG" "$TMP/broken"
run & job=$!
i=0; while ! grep -q WAITING "$TMP/out" 2>/dev/null && [ $i -lt 50 ]; do sleep 0.1; i=$((i + 1)); done
[ "$(cat "$CONFIG")" = "$(cat "$TMP/broken")" ]
printf '{\n  "notificationDisplayTime": 7000,\n}\n' >"$CONFIG"
wait $job
expect 'WAITING config.jsonc has a syntax error'
expect 'END 900 7000 \[\]'
grep -q '"osdDuration": 900' "$CONFIG"

rm "$CONFIG"
run
expect 'END 900 3000 \[\]'
grep -q '"osdDuration": 900' "$CONFIG"

# A setting that leaves the file, by hand or with an import, goes back to its default; one not saved yet stays.
cat >"$TMP/.config/ringo-shell/shell.qml" <<'EOF'
import Quickshell
import QtQuick
import "."

ShellRoot {
  Component.onCompleted: Config.s.osdDuration
  Timer { interval: 500; running: true; onTriggered: { console.log("BEFORE", Config.s.osdDuration, Config.s.gaps); Config.restore(`{ "osdDuration": 1200 }`); Config.set("cursorSize", 32) } }
  Timer { interval: 1500; running: true; onTriggered: { console.log("AFTER", Config.s.osdDuration, Config.s.gaps, Config.s.cursorSize, Object.keys(Config.saved)); Qt.quit() } }
}
EOF
printf '{ "osdDuration": 1500, "gaps": 20 }\n' >"$CONFIG"
run
expect 'BEFORE 1500 20'
expect 'AFTER 1200 6 32 .*osdDuration,cursorSize'

printf 'config jsonc: ok\n'
