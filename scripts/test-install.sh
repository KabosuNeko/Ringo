#!/bin/sh
# End-to-end test of install.sh in a throwaway sandbox: no real $HOME, no
# display server, no root, no network. Run from anywhere: sh scripts/test-install.sh
set -eu

REPO_DIR="$(cd "$(dirname "$0")/.." && pwd)"
REAL_HOME="$HOME"
FAKE_HOME="$(mktemp -d)"; OTHER_HOME="$(mktemp -d)"
STUB_BIN="$(mktemp -d)"; LOG="$(mktemp)"
cleanup() { rm -rf "$FAKE_HOME" "$OTHER_HOME" "$STUB_BIN" "$LOG"; }
trap cleanup EXIT
fail() { printf 'FAIL %s\n' "$1"; exit 1; }
pass() { printf 'ok   %s\n' "$1"; }
links() { find "$1" -type l | wc -l | tr -d ' '; }
stamp() { [ -e "$1" ] && stat -c %Y "$1" || echo absent; }

# run_install <home> [args...]: run install.sh with $HOME overridden, set $STATUS.
run_install() {
    home="$1"; shift
    set +e
    HOME="$home" sh "$REPO_DIR/install.sh" "$@" > "$LOG" 2>&1
    STATUS=$?
    set -e
}

REAL_CONFIG="$REAL_HOME/.config/ringo-shell/config.jsonc"
real_before="$(stamp "$REAL_CONFIG")"

# Stub the machine-facing commands: they only have to succeed, changing nothing.
for tool in yay sudo cc systemctl xdg-mime fc-list thunar; do
    printf '#!/bin/sh\nexit 0\n' > "$STUB_BIN/$tool"
    chmod +x "$STUB_BIN/$tool"
done
YAY_LOG="$STUB_BIN/yay.log"
printf '#!/bin/sh\necho "$*" >> "%s"\n' "$YAY_LOG" > "$STUB_BIN/yay"
CALLS="$STUB_BIN/calls.log"
for tool in gsettings xfconf-query; do
    printf '#!/bin/sh\necho "%s $*" >> "%s"\n' "$tool" "$CALLS" > "$STUB_BIN/$tool"
    chmod +x "$STUB_BIN/$tool"
done
PATH="$STUB_BIN:$PATH"; export PATH
export DBUS_SESSION_BUS_ADDRESS=unused

# install.sh downloads the Maple Mono NF font from the GitHub API. This stub
# keeps the test offline and makes the font step take its "no download
# available" path, which must not fail the install.
printf '#!/bin/sh\nexit 1\n' > "$STUB_BIN/curl"
chmod +x "$STUB_BIN/curl"

# 2. a target file stow does not own must abort before anything is linked.
mkdir -p "$FAKE_HOME/.config/niri"
printf 'hand written config\n' > "$FAKE_HOME/.config/niri/config.kdl"
run_install "$FAKE_HOME" --yes --non-interactive --profile core
[ "$STATUS" -eq 1 ] || fail "occupied \$HOME should abort with status 1 (got $STATUS)"
pass "occupied \$HOME aborts with status 1"
grep -q 'Stow would refuse to replace files already in \$HOME' "$LOG" || fail "stow pre-flight message missing"
pass "stow pre-flight message printed"
[ "$(links "$FAKE_HOME")" -eq 0 ] || fail "symlinks were created before the abort"
pass "zero symlinks in \$HOME after the abort"

# 3. free target: the core install really deploys everything.
rm -f "$FAKE_HOME/.config/niri/config.kdl"
run_install "$FAKE_HOME" --yes --non-interactive --profile core
[ "$STATUS" -eq 0 ] || fail "core install should succeed (status $STATUS)"
pass "core install exits 0"
expected="$(find "$REPO_DIR/home" -type f | wc -l | tr -d ' ')"
[ "$(links "$FAKE_HOME")" -eq "$expected" ] || fail "expected $expected symlinks, got $(links "$FAKE_HOME")"
pass "$expected symlinks deployed into \$HOME"
CONFIG="$FAKE_HOME/.config/ringo-shell/config.jsonc"
[ ! -L "$CONFIG" ] && cmp -s "$CONFIG" "$REPO_DIR/config.example.jsonc" || fail "config.jsonc should be a copy of the example"
pass "config.jsonc is the user's own copy"
grep -q '^-S --needed ' "$YAY_LOG" && ! grep -v -- '--needed' "$YAY_LOG" || fail "yay would reinstall packages that are already there"
pass "packages already installed are left alone"
grep -q 'gtk-theme Ringo$' "$CALLS" && grep -q 'icon-theme Reversal-Ringo$' "$CALLS" && grep -q 'cursor-theme Bibata-Modern-Amber$' "$CALLS" || fail "themes not set: $(cat "$CALLS")"
pass "the GTK, icon and cursor themes are set"
[ "$(grep -c '^xfconf-query -c thunar' "$CALLS")" -eq 5 ] || fail "Thunar should get five settings"
pass "Thunar gets its look"
grep -q 'Bibata-Modern-Amber was not downloaded' "$LOG" && [ -z "$(ls "$FAKE_HOME/.local/share/icons")" ] || fail "a failed cursor download should be reported and leave nothing"
pass "a failed cursor download is reported and the install goes on"
: > "$CALLS"
printf '{\n  "clockFormat": "h:mm AP",\n  "iconTheme": "Papirus",\n  // "cursorTheme": "Old",\n  "cursorTheme": ""\n}\n' > "$CONFIG"
run_install "$FAKE_HOME" --yes --non-interactive --profile core
[ "$STATUS" -eq 0 ] && grep -q 'h:mm AP' "$CONFIG" || fail "a second install should keep the settings"
pass "a second install keeps the settings"
! grep -q 'icon-theme' "$CALLS" && grep -q 'cursor-theme' "$CALLS" || fail "only the icon theme was picked: $(cat "$CALLS")"
pass "an icon theme picked in Settings stays"
OLD_CONFIG="$OTHER_HOME/config.jsonc"
mv "$CONFIG" "$OLD_CONFIG"; ln -s "$OLD_CONFIG" "$CONFIG"
run_install "$FAKE_HOME" --yes --non-interactive --profile core
[ "$STATUS" -eq 0 ] && [ ! -L "$CONFIG" ] && grep -q 'h:mm AP' "$CONFIG" || fail "a linked config.jsonc should become a file"
pass "a linked config.jsonc becomes a file with the same settings"
ln -sfn "$OTHER_HOME/gone" "$CONFIG"
run_install "$FAKE_HOME" --yes --non-interactive --profile core
[ "$STATUS" -eq 0 ] && [ ! -L "$CONFIG" ] && [ -s "$CONFIG" ] || fail "a dangling config.jsonc link should be replaced"
pass "a dangling config.jsonc link is replaced"
printf '#!/bin/sh\ncase "$*" in *enable*) exit 1 ;; esac\n' > "$STUB_BIN/sudo"
printf '#!/bin/sh\n[ "$1" != is-enabled ]\n' > "$STUB_BIN/systemctl"
run_install "$FAKE_HOME" --yes --non-interactive --profile core
[ "$STATUS" -eq 0 ] && grep -q 'Could not enable bluetooth' "$LOG" || fail "a service that cannot be enabled should not stop the install"
pass "a service that cannot be enabled is reported and the install goes on"
printf '#!/bin/sh\nexit 1\n' > "$STUB_BIN/cc"
run_install "$FAKE_HOME" --yes --non-interactive --profile core
[ "$STATUS" -eq 1 ] && grep -q 'qs was not built' "$LOG" || fail "a failed qs build should stop the install"
pass "failed qs build stops the install"

# 4. the font step runs (--yes), cannot download (curl stub) and must stay soft:
grep -q "Install the MapleMono-NF-unhinted.zip release into" "$LOG" ||
    fail "font step should print the manual hint when the download is unavailable"
pass "failed font download falls back to the manual hint"
[ ! -e "$FAKE_HOME/.local/share/fonts" ] ||
    fail "font step wrote font files without a successful download"
pass "no font files written when the download fails"

# 5. dry run changes nothing and succeeds.
run_install "$OTHER_HOME" --dry-run --non-interactive --profile core
[ "$STATUS" -eq 0 ] || fail "--dry-run should exit 0 (status $STATUS)"
pass "--dry-run --non-interactive --profile core exits 0"

# 6. the real $HOME was never touched by any of the above.
[ "$(stamp "$REAL_CONFIG")" = "$real_before" ] || fail "real \$HOME config.jsonc changed"
pass "real \$HOME untouched"

echo "all checks passed"
