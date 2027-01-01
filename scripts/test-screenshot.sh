#!/bin/sh
# screenshot.sh with stubs: what niri takes itself, and what grim takes, copies, writes and announces.
set -eu

SHOT=$(cd -- "$(dirname "$0")/../home/.local/bin" && pwd)/screenshot.sh
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT INT TERM
fail() { echo "FAIL $1"; cat "$TMP/log"; exit 1; }

export HOME="$TMP/home" TMP PATH="$TMP/bin:$PATH"
mkdir -p "$HOME" "$TMP/bin"
cat > "$TMP/bin/niri" <<'SH'
#!/bin/sh
case "$*" in
    *action*) echo "niri $*" >> "$TMP/log" ;;
    *focused-output) echo '{"name":"DP-1"}' ;;
    *focused-window) cat "$TMP/window" ;;
    *workspaces) echo '[{"id":1,"output":"eDP-1"},{"id":7,"output":"DP-1"}]' ;;
    *outputs) echo '{"eDP-1":{"logical":{"x":0,"y":0}},"DP-1":{"logical":{"x":1920,"y":10}}}' ;;
esac
SH
printf '#!/bin/sh\necho "grim $*" >> "$TMP/log"\nfor f; do :; done; echo png > "$f"\n' > "$TMP/bin/grim"
printf '#!/bin/sh\n[ ! -e "$TMP/esc" ] && echo "1,2 3x4"\n' > "$TMP/bin/slurp"
printf '#!/bin/sh\necho "copied $(cat)" >> "$TMP/log"\n' > "$TMP/bin/wl-copy"
printf '#!/bin/sh\necho "magick $4" >> "$TMP/log"; echo jpeg > "$4"\n' > "$TMP/bin/magick"
printf '#!/bin/sh\necho "note $*" >> "$TMP/log"\n' > "$TMP/bin/notify-send"
chmod +x "$TMP/bin/"*
shot() { : > "$TMP/log"; sh "$SHOT" "$@"; }

shot region 0 png false true true \~/Pics a
[ "$(cat "$TMP/log")" = "niri msg action screenshot --show-pointer false --send-notification true" ] || fail "niri's own region"
shot window 0 png true true false \~/Pics a
grep -q 'screenshot-window --show-pointer true --send-notification false' "$TMP/log" || fail "niri's own window"

shot region 0 jpeg true true true \~/Pics "a b"
grep -q '^grim -g 1,2 3x4 -c ' "$TMP/log" && grep -q '^copied png' "$TMP/log" && grep -q '^note .*a b.jpg' "$TMP/log" &&
    [ "$(cat "$HOME/Pics/a b.jpg")" = jpeg ] || fail "a region as JPEG"
shot screen 0 png false false false "$TMP/x" s
[ "$(grep -c . "$TMP/log")" = 1 ] && grep -q '^grim -o DP-1 /' "$TMP/log" && [ -s "$TMP/x/s.png" ] || fail "a screen without copy, pointer or notification"
echo '{"workspace_id":7,"layout":{"window_size":[800,600],"tile_pos_in_workspace_view":[6.4,41.0],"window_offset_in_tile":[2.0,2.0]}}' > "$TMP/window"
shot window 0 png false false false "$TMP/x" w
grep -q '^grim -g 1928,53 800x600 /' "$TMP/log" || fail "the window's place on its screen"
echo null > "$TMP/window"
! shot window 0 png false false false "$TMP/x" gone && grep -q 'No focused window' "$TMP/log" || fail "no window should be said"
: > "$TMP/esc"
shot region 0 png true false true "$TMP/x" esc
[ ! -s "$TMP/log" ] || fail "Escape should leave nothing"
echo "screenshot: ok"
