#!/bin/sh
# Runs the wallpaper engine's run/stop test inside a nested niri window, so the
# session's own wallpaper is never touched. Skips without Wayland or niri.
set -eu

TEST=${1:-$(dirname "$0")/../ringo-shell/build/test_wallpaper_run}
if [ -z "${WAYLAND_DISPLAY:-}" ] || ! command -v niri > /dev/null 2>&1; then
    echo "skip: needs a Wayland session and niri"
    exit 0
fi

TMP=$(mktemp -d)
NIRI=""
cleanup() {
    [ -n "$NIRI" ] && kill "$NIRI" 2> /dev/null
    rm -rf "$TMP"
}
trap cleanup EXIT INT TERM

: > "$TMP/niri.kdl"
env -u NIRI_SOCKET niri -c "$TMP/niri.kdl" > "$TMP/niri.log" 2>&1 &
NIRI=$!

i=0
until SOCK=$(grep -o 'wayland-[0-9]*' "$TMP/niri.log" | head -n 1) && [ -n "$SOCK" ]; do
    i=$((i + 1))
    if [ "$i" -gt 50 ]; then
        cat "$TMP/niri.log"
        exit 1
    fi
    sleep 0.1
done

WAYLAND_DISPLAY=$SOCK "$TEST"
