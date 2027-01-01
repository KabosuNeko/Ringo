#!/bin/sh
# The wallpaper picker's preview and a first start without a wallpaper, with a stub ringo-colors.
# Needs Quickshell, not a compositor.
set -eu

QS=${1:-qs}
REPO_DIR=$(cd -- "$(dirname "$0")/.." && pwd)
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT INT TERM

mkdir -p "$TMP/.config" "$TMP/.local/bin" "$TMP/pics" "$TMP/none"
cp -R "$REPO_DIR/home/.config/ringo-shell" "$TMP/.config/"
: >"$TMP/pics/a.png"; : >"$TMP/pics/b #1.png"; : >"$TMP/pics/c.png"; : >"$TMP/pics/d.png"
# the picture's name decides the background
cat >"$TMP/.local/bin/ringo-colors" <<'EOF'
#!/bin/sh
echo "$1 $2" >>"$HOME/calls"
[ "$1" = scan ] || { mkdir -p "$HOME/.cache/wal"; printf '%s\n' "$2" >"$HOME/.cache/wal/colors.json"; exit; }
sleep 0.15
case $2 in *a.png) bg=aa ;; *'b #1.png') bg=bb ;; *c.png) bg=cc ;; *d.png) bg=dd ;; *) bg=00 ;; esac
printf '{"special":{"background":"#%s0000","foreground":"#ffffff"},"colors":{' $bg
i=0; while [ $i -lt 16 ]; do [ $i -eq 0 ] || printf ,; printf '"color%s":"#808080"' $i; i=$((i + 1)); done
echo '}}'
EOF
chmod +x "$TMP/.local/bin/ringo-colors"

cat >"$TMP/.config/ringo-shell/wallpaper-test.qml" <<'EOF'
import Quickshell
import QtQuick
import QtTest

ShellRoot {
  id: root
  property var fails: []
  readonly property var wall: WallpaperController
  readonly property string pics: Quickshell.env("HOME") + "/pics"
  function check(name: string, got: var, want: var): void {
    if (got !== want) fails.push(`${name}: got ${JSON.stringify(got)}, want ${JSON.stringify(want)}`)
  }
  function shade(): string { return (Theme.preview ?? { special: {} }).special.background ?? "" }

  FloatingWindow {
    implicitWidth: 600; implicitHeight: 300
    Item { TestEvent { id: keys } }
    Loader {
      id: picker
      anchors.fill: parent
      active: false
      sourceComponent: WallpaperSwitcher { shown: true; onCloseRequested: picker.active = false }
      onLoaded: item.forceActiveFocus()
    }
  }
  function grid(item: Item): Item {
    for (const c of item.children) { const hit = c.cellWidth !== undefined ? c : grid(c); if (hit) return hit }
    return null
  }
  function texts(item: Item): string {
    return [...item.children].map(c => (c.visible && c.text ? c.text : "") + texts(c)).join("")
  }

  property int step: 0
  readonly property var steps: [
    () => { Config.s.wallpapersDir = "~/pics"; wall.start() },
    () => {
      check("no wallpaper is no error", wall.error, "")
      check("no wallpaper still has colours", wall.busy || Theme.swatches.length === 0, false)
      wall.apply(pics + "/a.png")
    },
    () => { check("applied", wall.path, pics + "/a.png"); picker.active = true },
    () => {
      check("the picker starts on the wallpaper", grid(picker.item).currentIndex, 0)
      check("opening it previews nothing", wall.previewPath, "")
      // faster than wal: a, then four moves in one go
      for (const p of ["b #1", "c", "d", "c"]) wall.preview(`${pics}/${p}.png`)
    },
    () => {
      check("colours follow the last one", shade(), "#cc0000")
      check("its picture is on screen", wall.source.includes("/c.png"), true)
      check("the wallpaper stays", wall.path + StateStore.get("wallpaper.path", ""), pics + "/a.png" + pics + "/a.png")
      picker.active = false
    },
    () => {
      check("closing puts the colours back", shade(), "")
      check("and the picture", wall.source.includes("/a.png"), true)
      picker.active = true
    },
    () => keys.keyClick(Qt.Key_Right, Qt.NoModifier, -1),
    () => {
      check("moving previews", shade(), "#bb0000")
      keys.keyClick(Qt.Key_Escape, Qt.NoModifier, -1)
    },
    () => {
      check("Escape closes it", picker.active, false)
      check("and puts the wallpaper back", wall.source.includes("/a.png"), true)
      picker.active = true
    },
    () => keys.keyClick(Qt.Key_Right, Qt.NoModifier, -1),
    () => keys.keyClick(Qt.Key_Return, Qt.NoModifier, -1),
    () => {
      check("Enter closes it", picker.active, false)
      check("Enter keeps it", wall.path, pics + "/b #1.png")
      check("the preview is over", wall.previewPath + shade(), "")
      wall.preview(pics + "/c.png")
    },
    () => { check("a second look works", shade(), "#cc0000"); wall.preview(""); wall.preview(pics + "/c.png") },
    () => {
      check("so does the same picture again", shade(), "#cc0000")
      wall.preview("")
      Config.s.wallpapersDir = "~/gone"
      picker.active = true
    },
    () => {
      check("a missing folder is named", texts(picker.item).includes("No such folder:\n~/gone"), true)
      picker.item.choose()
      picker.active = false
      Config.s.wallpapersDir = "~/none"
    },
    () => picker.active = true,
    () => {
      check("an empty folder is named", texts(picker.item).includes("No pictures in\n~/none"), true)
      check("nothing was chosen there", wall.path, pics + "/b #1.png")
      console.log(fails.length ? "FAIL " + fails.join("\nFAIL ") : "wallpaper: ok")
      Qt.exit(fails.length ? 1 : 0)
    }
  ]
  Timer { interval: 500; running: true; repeat: true; onTriggered: root.steps[root.step++]() }
}
EOF

export HOME="$TMP" XDG_STATE_HOME="$TMP/state" QT_QPA_PLATFORM="${QT_QPA_PLATFORM:-offscreen}"
unset XDG_CACHE_HOME
status=0
timeout 30 "$QS" -p "$TMP/.config/ringo-shell/wallpaper-test.qml" >"$TMP/log" 2>&1 || status=$?
grep -oE 'FAIL .*|wallpaper: ok' "$TMP/log" || cat "$TMP/log"
[ "$status" -eq 0 ] || exit "$status"
# a, c and b were applied or looked at; d was passed over
! grep -q 'scan .*/d.png' "$TMP/calls" || { echo "FAIL pictures passed over were scanned"; exit 1; }
[ "$(grep -c '^apply' "$TMP/calls")" -eq 3 ] || { echo "FAIL a preview reached the apps:"; cat "$TMP/calls"; exit 1; }
