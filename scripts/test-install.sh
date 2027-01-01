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
for tool in yay sudo systemctl fc-list thunar; do
    printf '#!/bin/sh\nexit 0\n' > "$STUB_BIN/$tool"
    chmod +x "$STUB_BIN/$tool"
done
printf '#!/bin/sh\nwhile [ "$1" != -o ]; do shift; done; echo qs > "$2"\n' > "$STUB_BIN/cc"; chmod +x "$STUB_BIN/cc"
YAY_LOG="$STUB_BIN/yay.log"
printf '#!/bin/sh\necho "$*" >> "%s"\n' "$YAY_LOG" > "$STUB_BIN/yay"
CALLS="$STUB_BIN/calls.log"
for tool in gsettings xfconf-query xdg-mime; do
    printf '#!/bin/sh\necho "%s $*" >> "%s"\n' "$tool" "$CALLS" > "$STUB_BIN/$tool"
    chmod +x "$STUB_BIN/$tool"
done
PATH="$STUB_BIN:$PATH"; export PATH
export DBUS_SESSION_BUS_ADDRESS=unused
export RINGO_APPS_DIR="$STUB_BIN" RINGO_DMI_DIR="$STUB_BIN"
: > "$STUB_BIN/mpv.desktop"
: > "$STUB_BIN/feh.desktop"

# install.sh downloads the Maple Mono NF font from the GitHub API. This stub
# keeps the test offline and makes the font step take its "no download
# available" path, which must not fail the install.
printf '#!/bin/sh\nexit 1\n' > "$STUB_BIN/curl"
chmod +x "$STUB_BIN/curl"

# a target file stow does not own must abort before anything is linked.
mkdir -p "$FAKE_HOME/.config/niri"
printf 'hand written config\n' > "$FAKE_HOME/.config/niri/config.kdl"
run_install "$FAKE_HOME" --yes --non-interactive --profile core
[ "$STATUS" -eq 1 ] || fail "occupied \$HOME should abort with status 1 (got $STATUS)"
pass "occupied \$HOME aborts with status 1"
grep -q 'Stow would refuse to replace files already in \$HOME' "$LOG" || fail "stow pre-flight message missing"
pass "stow pre-flight message printed"
[ "$(links "$FAKE_HOME")" -eq 0 ] || fail "symlinks were created before the abort"
pass "zero symlinks in \$HOME after the abort"

# free target: the core install really deploys everything.
rm -f "$FAKE_HOME/.config/niri/config.kdl"
run_install "$FAKE_HOME" --yes --non-interactive --profile core
[ "$STATUS" -eq 0 ] || fail "core install should succeed (status $STATUS)"
pass "core install exits 0"
expected="$(find "$REPO_DIR/home" -type f | wc -l | tr -d ' ')"
[ "$(links "$FAKE_HOME")" -eq "$expected" ] || fail "expected $expected symlinks, got $(links "$FAKE_HOME")"
pass "$expected symlinks deployed into \$HOME"
[ -s "$FAKE_HOME/.local/bin/qs" ] || fail "qs was not built"
pass "qs is built"
CONFIG="$FAKE_HOME/.config/ringo-shell/config.jsonc"
[ ! -L "$CONFIG" ] && cmp -s "$CONFIG" "$REPO_DIR/config.example.jsonc" || fail "config.jsonc should be a copy of the example"
pass "config.jsonc is the user's own copy"
grep -q '^-S --needed ' "$YAY_LOG" && ! grep -v -- '--needed' "$YAY_LOG" || fail "yay would reinstall packages that are already there"
pass "packages already installed are left alone"
grep -q 'gtk-theme Ringo$' "$CALLS" && grep -q 'icon-theme Reversal-Ringo$' "$CALLS" && grep -q 'cursor-theme Bibata-Modern-Amber$' "$CALLS" || fail "themes not set: $(cat "$CALLS")"
pass "the GTK, icon and cursor themes are set"
[ "$(grep -c '^xfconf-query -c thunar' "$CALLS")" -eq 5 ] || fail "Thunar should get five settings"
pass "Thunar gets its look"
grep -q '^xdg-mime default mpv.desktop video/mp4 ' "$CALLS" && grep -q '^xdg-mime default feh.desktop image/png ' "$CALLS" && ! grep -q FileRoller "$CALLS" || fail "only installed apps should become defaults"
pass "mpv opens video and music, feh pictures, and an app that is not installed is skipped"
[ ! -e "$FAKE_HOME/Pictures/Wallpapers" ] && ! grep -qi wallpapers "$LOG" || fail "the wallpaper folder is the user's"
pass "no wallpaper folder is made or mentioned"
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

# Firefox: only in the full profile, which also offers to build yay
for tool in git makepkg; do printf '#!/bin/sh\n' > "$STUB_BIN/$tool"; chmod +x "$STUB_BIN/$tool"; done
MOZ="$FAKE_HOME/.config/mozilla/firefox"; OLD="$FAKE_HOME/.mozilla/firefox/old"
mkdir -p "$MOZ/a b.default" "$MOZ/mine/chrome" "$OLD/chrome"
printf '[Profile0]\nPath=a b.default\n[Profile1]\nPath=mine\n[Profile2]\nPath=gone\n' > "$MOZ/profiles.ini"
printf '[Profile0]\nPath=old\n' > "$FAKE_HOME/.mozilla/firefox/profiles.ini"
echo own > "$MOZ/mine/chrome/userChrome.css"; echo older > "$MOZ/mine/chrome/userChrome.css.bak"; echo own > "$MOZ/mine/user.js"
ln -s /x/Loom/firefox/chrome/userChrome.css "$OLD/chrome/userChrome.css"
ln -s /x/Loom/firefox/user.js "$OLD/user.js"
firefox_files() { find "$FAKE_HOME/.mozilla" "$FAKE_HOME/.config/mozilla" -printf '%p %l\n' | sort; }
before="$(firefox_files)"
run_install "$FAKE_HOME" --yes --non-interactive --profile core
run_install "$FAKE_HOME" --yes --dry-run --non-interactive --profile full
[ "$STATUS" -eq 0 ] && [ "$(firefox_files)" = "$before" ] || fail "core and --dry-run should leave Firefox alone"
grep -q 'dry-run.*ln -sfn .*/firefox/user.js' "$LOG" || fail "--dry-run should say what it would link"
pass "the core profile and --dry-run leave Firefox alone"
printf '#!/bin/sh\nexit 1\n' > "$STUB_BIN/pywalfox"; chmod +x "$STUB_BIN/pywalfox"
printf '#!/bin/sh\ncase "$*" in *yuzufox*) exit 1 ;; esac\n' > "$STUB_BIN/yay"
run_install "$FAKE_HOME" --yes --non-interactive --profile full
[ "$STATUS" -eq 0 ] && grep -q 'YuzuFox was not installed' "$LOG" && grep -q 'pywalfox was not registered' "$LOG" ||
    fail "a failed Firefox step should be reported and passed over"
pass "failed Firefox steps are reported and the install goes on"
for file in chrome/userChrome.css chrome/userContent.css user.js; do
    for profile in "$MOZ/a b.default" "$OLD"; do
        [ "$(readlink "$profile/$file")" = "$REPO_DIR/firefox/$file" ] || fail "$profile/$file is not linked"
    done
done
pass "the Firefox theme is linked into every profile, over Loom's links"
[ "$(cat "$MOZ/mine/chrome/userChrome.css.bak")" = own ] && [ "$(cat "$MOZ/mine/chrome/userChrome.css.bak.~1~")" = older ] &&
    [ "$(cat "$MOZ/mine/user.js")" = own ] && grep -q "mine/user.js is your own" "$LOG" || fail "the user's own Firefox files should be kept"
pass "the user's own userChrome.css and user.js are kept"
after="$(firefox_files)"
printf '#!/bin/sh\n' > "$STUB_BIN/pywalfox"
run_install "$FAKE_HOME" --yes --non-interactive --profile full
[ "$STATUS" -eq 0 ] && [ "$(firefox_files | grep -v native-messaging)" = "$after" ] || fail "a second run should change nothing"
[ "$(readlink "$FAKE_HOME/.config/mozilla/native-messaging-hosts/pywalfox.json")" = "$FAKE_HOME/.mozilla/native-messaging-hosts/pywalfox.json" ] ||
    fail "pywalfox's host is not linked"
pass "a second run changes nothing, and pywalfox's host is linked"

printf '#!/bin/sh\ncase "$*" in *enable*) exit 1 ;; esac\n' > "$STUB_BIN/sudo"
printf '#!/bin/sh\n[ "$1" != is-enabled ]\n' > "$STUB_BIN/systemctl"
run_install "$FAKE_HOME" --yes --non-interactive --profile core
[ "$STATUS" -eq 0 ] && grep -q 'Could not enable bluetooth' "$LOG" || fail "a service that cannot be enabled should not stop the install"
pass "a service that cannot be enabled is reported and the install goes on"
printf '#!/bin/sh\nexit 1\n' > "$STUB_BIN/cc"
run_install "$FAKE_HOME" --yes --non-interactive --profile core
[ "$STATUS" -eq 1 ] && grep -q 'qs was not built' "$LOG" || fail "a failed qs build should stop the install"
pass "failed qs build stops the install"

# the font step runs (--yes), cannot download (curl stub) and must stay soft:
grep -q "Install the MapleMono-NF-unhinted.zip release into" "$LOG" ||
    fail "font step should print the manual hint when the download is unavailable"
pass "failed font download falls back to the manual hint"
[ ! -e "$FAKE_HOME/.local/share/fonts" ] ||
    fail "font step wrote font files without a successful download"
pass "no font files written when the download fails"

# dry run changes nothing and succeeds.
run_install "$OTHER_HOME" --dry-run --non-interactive --profile core
[ "$STATUS" -eq 0 ] || fail "--dry-run should exit 0 (status $STATUS)"
pass "--dry-run --non-interactive --profile core exits 0"

run_install "$OTHER_HOME" --yes --dry-run --non-interactive --profile full
! grep -q asusctl "$LOG" || fail "asusctl is for ASUS laptops only"
echo "ASUSTeK COMPUTER INC." > "$STUB_BIN/sys_vendor"
run_install "$OTHER_HOME" --yes --dry-run --non-interactive --profile core
! grep -q asusctl "$LOG" || fail "the core profile skips asusctl"
run_install "$OTHER_HOME" --yes --dry-run --non-interactive --profile full
[ "$STATUS" -eq 0 ] && grep -q 'yay -S --needed --noconfirm asusctl' "$LOG" || fail "an ASUS laptop should be offered asusctl"
pass "asusctl is offered on an ASUS laptop, in the full profile"
printf '#!/bin/sh\ncase "$*" in *asusctl*) exit 1 ;; esac\n' > "$STUB_BIN/yay"; printf '#!/bin/sh\n' > "$STUB_BIN/sudo"
run_install "$FAKE_HOME" --yes --non-interactive --profile full
grep -q 'asusctl was not set up' "$LOG" && grep -q 'Firefox theme linked' "$LOG" || fail "a failed asusctl should be reported and passed over"
pass "a failed asusctl is reported and the install goes on"

# the real $HOME was never touched by any of the above.
[ "$(stamp "$REAL_CONFIG")" = "$real_before" ] || fail "real \$HOME config.jsonc changed"
pass "real \$HOME untouched"

echo "all checks passed"
