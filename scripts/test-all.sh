#!/bin/sh
# Every check that needs no running niri, as many at once as there are cores. CI runs this too.
# Quiet unless something fails.
set -u

cd "$(dirname "$0")/.." || exit 1
OUT=$(mktemp -d)
trap 'rm -rf "$OUT"' EXIT INT TERM
export OUT QT_QPA_PLATFORM=offscreen

# one check a line; scripts/test-* are found by themselves
{
    for t in scripts/test-*.sh; do [ "$t" = scripts/test-all.sh ] || echo "sh $t"; done
    for t in scripts/test-*.js; do echo "node $t"; done
    echo 'sh -n install.sh'
    echo 'scripts/gen-keybinds-doc.sh --check'
    # by shebang: scratchpad.sh is Python behind a .sh name
    echo 'grep -lE "^#!.*\b(sh|bash|dash|ksh)\b" install.sh home/.local/bin/* scripts/*.sh | xargs shellcheck --severity=warning'
    # qmlformat only parses: no Quickshell types needed
    for f in home/.config/ringo-shell/*.qml home/.config/ringo-shell/settings/*.qml; do echo "/usr/lib/qt6/bin/qmlformat $f > /dev/null"; done
} > "$OUT/list"

# shellcheck disable=SC2016 # expanded by the inner sh
tr '\n' '\0' < "$OUT/list" | xargs -0 -P "$(nproc)" -I{} sh -c '
    log=$(mktemp "$OUT/XXXXXX.log")
    sh -c "$1" > "$log" 2>&1 && exit
    { echo "== FAIL $1"; tail -n 40 "$log"; } > "$log.failed"
' sh {}

cat "$OUT"/*.failed 2> /dev/null && exit 1
echo "all $(wc -l < "$OUT/list") checks: ok"
