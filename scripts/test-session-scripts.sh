#!/bin/sh
# ringo-shell restarting a dead shell, and clip-store.sh, with stubs for qs and cliphist.
set -eu

BIN=$(cd -- "$(dirname "$0")/../home/.local/bin" && pwd)
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT INT TERM
fail() { echo "FAIL $1"; exit 1; }

export HOME="$TMP" XDG_RUNTIME_DIR="$TMP" RINGO_RESTART_DELAY=0 NIRI_SOCKET="$TMP/niri.sock"
mkdir -p "$TMP/.local/bin"
# the nth start does what line n of "plan" says
cat > "$TMP/.local/bin/qs" <<'EOF'
#!/bin/sh
echo "${QS_DISABLE_CRASH_HANDLER:-} $*" >> "$HOME/starts"
eval "$(sed -n "$(grep -c . "$HOME/starts")p" "$HOME/plan")"
EOF
printf '#!/bin/sh\n[ ! -e "$HOME/niri-gone" ]\n' > "$TMP/.local/bin/niri"
chmod +x "$TMP/.local/bin/"*
PATH="$TMP/.local/bin:$PATH"; export PATH
starts() { # <plan> -> the number of starts
    printf '%b\n' "$1" > "$TMP/plan"; : > "$TMP/starts"
    timeout 20 bash "$BIN/ringo-shell" 2> /dev/null || true
    grep -c . "$TMP/starts"
}

[ "$(starts 'kill -SEGV $$\nkill -KILL $$\nexit 0')" -eq 3 ] || fail "a crash and a SIGKILL should each start it again"
grep -qx "1 -n -p $TMP/.config/ringo-shell" "$TMP/starts" || fail "wrong command: $(cat "$TMP/starts")"
[ "$(starts 'kill -TERM $$\nexit 0')" -eq 1 ] || fail "pkill should stop it for good"
[ "$(starts 'exit 1\nexit 1\nexit 1\nexit 1\nexit 1\nexit 1\nexit 1')" -eq 5 ] || fail "a shell that cannot start should be given up on"
touch "$TMP/niri-gone"
[ "$(starts 'exit 1\nexit 0')" -eq 1 ] || fail "it should not outlive its niri and start in the next session"
[ "$(NIRI_SOCKET='' starts 'exit 1\nexit 0')" -eq 2 ] || fail "without a niri to ask it should still restart"
rm "$TMP/niri-gone"

printf '#!/bin/sh\necho "$*" >> "$HOME/cliphist"; cat >> "$HOME/cliphist"\n' > "$TMP/.local/bin/cliphist"
chmod +x "$TMP/.local/bin/cliphist"
echo kept | sh "$BIN/clip-store.sh"
touch "$TMP/ringo-clipboard-paused"
echo secret | sh "$BIN/clip-store.sh"
[ "$(cat "$TMP/cliphist")" = "-max-items 200 store
kept" ] || fail "cliphist got: $(cat "$TMP/cliphist")"

# the second Mod+F11 stops a recording without knowing the folder it was started with
printf '#!/bin/sh\necho "$*" >> "$HOME/said"\n' > "$TMP/.local/bin/ringo-shell"
printf '#!/bin/sh\nfor file; do :; done\necho video > "$file"\nuntil [ -e "$HOME/ringo_recording.pid" ]; do sleep 0.1; done\nwhile [ -e "$HOME/ringo_recording.pid" ]; do sleep 0.1; done\n' > "$TMP/.local/bin/wl-screenrec"
chmod +x "$TMP/.local/bin/"*
RINGO_RECORD_DIR="$TMP/films" sh "$BIN/record.sh" no-sound & job=$!
i=0; while ! grep -q "press Mod+F11" "$TMP/said" 2>/dev/null && [ $i -lt 50 ]; do sleep 0.1; i=$((i + 1)); done
sh "$BIN/record.sh"
wait $job
grep -q "Saved to $TMP/films " "$TMP/said" && [ ! -e "$TMP/Videos" ] || fail "stopping named the wrong folder: $(cat "$TMP/said")"

echo 'session scripts: ok'
