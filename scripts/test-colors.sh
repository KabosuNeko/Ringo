#!/bin/sh
# ringo-colors with stubs for wal, fish and gsettings: what it scans, and which apps get the colours.
set -eu

COLORS=$(cd -- "$(dirname "$0")/../home/.local/bin" && pwd)/ringo-colors
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT INT TERM
fail() { echo "FAIL $1"; exit 1; }

export HOME="$TMP/home" PATH="$TMP/bin:$PATH" RINGO_FOLDER_ICONS="$TMP/reversal"
mkdir -p "$HOME/.config/Equicord" "$HOME/.config/qt6ct" "$TMP/bin" "$RINGO_FOLDER_ICONS"
cat > "$TMP/bin/wal" <<'SH'
#!/bin/sh
echo "$*" >> "$HOME/wal"
case "$*" in "-f pale "*) exit 1 ;; "-i $HOME/bad.png "*) echo "no colours" >&2; exit 1 ;; esac
out=${PYWAL_CACHE_DIR:-$HOME/.cache/wal}
mkdir -p "$out"
echo "$out" > "$out/colors.json"
echo 'set fish_color_command abcdef' > "$out/colors.fish"
echo theme > "$out/pywal-vencord.theme.css"
echo theme > "$out/btopwal.theme"
SH
printf '#!/bin/sh\necho "$*" >> "$HOME/fish"\n' > "$TMP/bin/fish"
cat > "$TMP/bin/gsettings" <<'SH'
#!/bin/sh
case $1 in get) echo "'$(cat "$HOME/$3")'" ;; set) echo "$4" > "$HOME/$3" ;; esac
SH
printf '#!/bin/sh\n[ -s "$HOME/.cache/wal/colors.json" ] && echo "$*" > "$HOME/pywalfox"\nexec sleep 30\n' > "$TMP/bin/pywalfox"
chmod +x "$TMP/bin/"*

: > "$HOME/a b.png"; : > "$HOME/bad.png"
[ "$(sh "$COLORS" scan "$HOME/a b.png" "")" = "$HOME/.cache/ringo-shell/scan" ] || fail "a scan should stay out of the cache apps read"
grep -q "^-i $HOME/a b.png " "$HOME/wal" || fail "wal scanned: $(cat "$HOME/wal")"
sh "$COLORS" scan "$HOME/a b.png" pale > /dev/null || fail "a light theme should be found too"
grep -q '^-l -f pale ' "$HOME/wal" || fail "a light theme needs -l"
status=0; sh "$COLORS" scan "$HOME/gone.png" 2> /dev/null || status=$?
[ "$status" -eq 66 ] || fail "a missing picture should exit 66 (got $status)"
[ "$(sh "$COLORS" scan "$HOME/bad.png" 2>&1)" = "no colours" ] || fail "wal's own message was lost"

echo Ringo > "$HOME/gtk-theme"; echo Papirus > "$HOME/icon-theme"
echo '<path fill="#F5AA1E"/>' > "$RINGO_FOLDER_ICONS/folder.svg"
json='{"special":{"background":"#000000","accent":"#abcdef"}}'
started=$(date +%s)
sh "$COLORS" apply "$json" "#f5aa1e" "#123456"
[ $(($(date +%s) - started)) -lt 4 ] || fail "a stuck pywalfox held the colours up"
i=0; while [ ! -s "$HOME/pywalfox" ] && [ $i -lt 30 ]; do sleep 0.1; i=$((i + 1)); done
[ "$(cat "$HOME/pywalfox")" = update ] || fail "Firefox did not hear of new colours"
[ "$(cat "$HOME/.cache/ringo-shell/colors.json")" = "$json" ] || fail "wal got other colours"
grep -q "^-f $HOME/.cache/ringo-shell/colors.json " "$HOME/wal" || fail "wal did not render the colours"
grep -q 'set -U' "$HOME/fish" || fail "open fish shells did not get the colours"
[ -s "$HOME/.config/Equicord/themes/pywal-vencord.theme.css" ] || fail "Equicord got no theme"
[ ! -e "$HOME/.config/btop" ] || fail "a folder was made for an app that is not set up"
icons="$HOME/.local/share/icons/Reversal-Ringo"
[ "$(cat "$icons/scalable/places/folder.svg")" = '<path fill="#123456"/>' ] || fail "the folder icon kept its yellow"
[ "$(cat "$HOME/gtk-theme")" = Ringo-b ] && [ -L "$HOME/.local/share/themes/Ringo-b" ] || fail "open GTK apps were not told"
[ "$(cat "$HOME/icon-theme")" = Papirus ] || fail "an icon theme the user picked was replaced"
echo Reversal-Ringo-b > "$HOME/icon-theme"
touch "$icons/scalable/places/mark"
sh "$COLORS" apply "$json" "#f5aa1e" "#123456"
[ "$(cat "$HOME/gtk-theme") $(cat "$HOME/icon-theme")" = "Ringo Reversal-Ringo" ] || fail "the names should go back and forth"
[ -e "$icons/scalable/places/mark" ] || fail "the same accent wrote the icons again"

RINGO_FOLDER_ICONS="$TMP/none" sh "$COLORS" apply "$json" "#f5aa1e" "#123456"
[ -z "$(ls "$icons/scalable/places")" ] && grep -q 'Adwaita' "$icons/index.theme" || fail "without Reversal the theme should only hand icons on"

echo 'colors: ok'
