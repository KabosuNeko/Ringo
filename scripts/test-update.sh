#!/bin/sh
# ringo-update in a clone with its own remote and $HOME; pacman and cc are stubs.
set -eu

REPO_DIR=$(cd -- "$(dirname "$0")/.." && pwd)
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT INT TERM
fail() { echo "FAIL $1"; [ ! -e "$TMP/log" ] || cat "$TMP/log"; exit 1; }

export HOME="$TMP/home" PATH="$TMP/bin:$PATH" GIT_CONFIG_GLOBAL="$TMP/gitconfig" GIT_CONFIG_NOSYSTEM=1
mkdir -p "$HOME" "$TMP/bin" "$TMP/up"
git config --global user.name t; git config --global user.email t@example.invalid; git config --global init.defaultBranch main
printf '#!/bin/sh\necho new-package\nexit 127\n' > "$TMP/bin/pacman"
printf '#!/bin/sh\nwhile [ "$1" != -o ]; do shift; done; cp /bin/true "$2"; echo built >> "$HOME/builds"\n' > "$TMP/bin/cc"
chmod +x "$TMP/bin/"*

cp -R "$REPO_DIR/home" "$REPO_DIR/pkg.txt" "$TMP/up/"
rm -f "$TMP/up/home/.config/ringo-shell/config.jsonc"
git -C "$TMP/up" init -q; git -C "$TMP/up" add -A; git -C "$TMP/up" commit -qm one
git clone -q "$TMP/up" "$TMP/Ringo"
stow -d "$TMP/Ringo" --no-folding -t "$HOME" home
update() { "$HOME/.local/bin/ringo-update" "$@" > "$TMP/log" 2>&1; }

echo new > "$TMP/up/home/.config/new-file"; git -C "$TMP/up" add -A; git -C "$TMP/up" commit -qm two
echo mine >> "$TMP/Ringo/pkg.txt"
! update && grep -q 'not committed' "$TMP/log" && [ ! -e "$HOME/.config/new-file" ] || fail "uncommitted changes should stop it"
git -C "$TMP/Ringo" checkout -q pkg.txt

# Settings > Appearance writes the icon theme through the link
sed -i --follow-symlinks 's/^icon_theme=.*/icon_theme=Papirus/' "$HOME/.config/qt6ct/qt6ct.conf"
update || fail "an update should pass"
[ "$(cat "$HOME/.config/new-file")" = new ] || fail "a new file was not linked"
grep -q '^icon_theme=Papirus' "$HOME/.config/qt6ct/qt6ct.conf" || fail "the icon theme picked in Settings was lost"
grep -q 'yay -S --needed new-package' "$TMP/log" || fail "a missing package was not named"
[ "$(cat "$HOME/builds")" = built ] && [ -x "$HOME/.local/bin/qs" ] || fail "a missing qs should be built"
update || fail "a second update should pass"
[ "$(cat "$HOME/builds")" = built ] || fail "a qs that runs should not be built again"

git -C "$TMP/Ringo" -c user.name=t commit -q --allow-empty -m local
echo three > "$TMP/up/three"; git -C "$TMP/up" add -A; git -C "$TMP/up" commit -qm three
! update || fail "a branch that has moved apart should stop it"
printf '#!/bin/sh\nexit 1\n' > "$TMP/bin/cc"
! update qs && grep -q 'qs was not built' "$TMP/log" && [ -x "$HOME/.local/bin/qs" ] || fail "a failed build should say so and keep the old qs"
echo "update: ok"
