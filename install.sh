#!/bin/sh
set -eu

RINGO_DIR="$(cd "$(dirname "$0")" && pwd)"
PKG_FILE="$RINGO_DIR/pkg.txt"

usage() {
    cat <<'EOF'
Ringo installer for Arch Linux (Niri + Wayland only).

Without flags it asks before every step: installs the yay AUR helper, the
packages listed in pkg.txt, deploys the dotfiles with GNU Stow, downloads the
Maple Mono NF font and the Bibata cursor, applies GTK and Thunar settings,
sets up Firefox, enables the system services and builds qs, the command that
runs the shell.

Flags:
  --help                Print this help and exit.
  --dry-run             Print every action that would be taken and change
                        nothing: no package installs, no stow, no file copies,
                        no git clones, no downloads, no sudo.
  --yes                 Answer yes to every confirmation prompt.
  --non-interactive     Never read stdin. Optional prompts are answered no, so
                        only the steps that need no confirmation are performed
                        and the required packages (stow, git, yay) must
                        already be installed. Combined with --yes the optional
                        prompts are answered yes instead.
  --profile core|full   core installs the dependencies and deploys the
                        dotfiles, skipping the optional steps (yay, fish, Firefox).
                        full (default) is the complete install.
EOF
}

DRY_RUN=0
ASSUME_YES=0
NON_INTERACTIVE=0
PROFILE=full

while [ "$#" -gt 0 ]; do
    case "$1" in
        --help|-h)
            usage
            exit 0
            ;;
        --dry-run)
            DRY_RUN=1
            ;;
        --yes)
            ASSUME_YES=1
            ;;
        --non-interactive)
            NON_INTERACTIVE=1
            ;;
        --profile)
            if [ "$#" -lt 2 ]; then
                echo "XXX [ERROR] --profile needs an argument: core or full." >&2
                exit 2
            fi
            shift
            case "$1" in
                core|full)
                    PROFILE="$1"
                    ;;
                *)
                    echo "XXX [ERROR] Unknown profile '$1'. Expected core or full." >&2
                    exit 2
                    ;;
            esac
            ;;
        *)
            echo "XXX [ERROR] Unknown option: $1" >&2
            usage >&2
            exit 2
            ;;
    esac
    shift
done

# run executes a command, or only prints it under --dry-run.
run() {
    if [ "$DRY_RUN" -eq 1 ]; then
        echo "[dry-run] $*"
        return 0
    fi
    "$@"
}

# report prints the result of an action only when the action really ran;
# --dry-run already printed the command itself.
report() {
    if [ "$DRY_RUN" -eq 0 ]; then
        echo "$1"
    fi
}

# ask answers a confirmation prompt: "y" for --yes, "n" without touching stdin
# for --non-interactive, otherwise it reads the answer from stdin.
ask() {
    if [ "$ASSUME_YES" -eq 1 ]; then
        printf "%s (y/n): y (--yes)\n" "$1"
        return 0
    fi
    if [ "$NON_INTERACTIVE" -eq 1 ]; then
        printf "%s (y/n): n (--non-interactive)\n" "$1"
        return 1
    fi
    printf "%s (y/n): " "$1"
    confirm=""
    read -r confirm
    [ "$confirm" = y ] || [ "$confirm" = Y ]
}

if [ "$NON_INTERACTIVE" -eq 1 ]; then
    # Never prompt for the sudo password either; a cached timestamp is required.
    if ! run sudo -n -v; then
        echo "XXX [ERROR] --non-interactive needs cached sudo credentials. Run 'sudo -v' first." >&2
        exit 1
    fi
else
    run sudo -v
fi

if [ "$PROFILE" = full ]; then
    if ask "===> Install yay (AUR helper)?"; then
        if [ "$DRY_RUN" -eq 1 ]; then
            YAY_DIR="/tmp/yay"
        else
            YAY_DIR="$(mktemp -d)" || exit 1
        fi
        if ! run git clone https://aur.archlinux.org/yay-bin.git "$YAY_DIR"; then
            [ "$DRY_RUN" -eq 1 ] || rm -rf "$YAY_DIR"
            echo "XXX [ERROR] Failed to clone yay-bin repository." >&2
            exit 1
        fi
        if ! run sh -c 'cd "$1" && makepkg -si --noconfirm' sh "$YAY_DIR"; then
            [ "$DRY_RUN" -eq 1 ] || rm -rf "$YAY_DIR"
            echo "XXX [ERROR] makepkg failed to build/install yay." >&2
            exit 1
        fi
        run rm -rf "$YAY_DIR"
    else
        echo ":: Skipping yay installation."
    fi
else
    echo ":: [core] Skipping yay installation."
fi

if ! command -v yay > /dev/null 2>&1; then
    echo "XXX [ERROR] yay is not installed. Cannot proceed with package installation." >&2
    echo "    Install yay manually and rerun, or answer 'y' above." >&2
    exit 1
fi

for pkg in stow git; do
    if command -v "$pkg" > /dev/null 2>&1; then
        echo ":: $pkg ... found"
    else
        echo "XXX [MISSING] $pkg"
        if ask "===> Install $pkg now?"; then
            run yay -S --needed --noconfirm "$pkg"
        else
            echo "XXX [ERROR] $pkg is required. Exiting." >&2
            exit 1
        fi
    fi
done

if ask "===> Install packages from pkg.txt?"; then
    run yay -S --needed --noconfirm - < "$PKG_FILE"
else
    echo ":: Skipping package installation."
fi

run mkdir -p "$HOME/Pictures/Screenshots"

if ask "===> Deploy dotfiles via GNU Stow (symlinks)?"; then
    echo ":: Deploying configs and scripts to \$HOME..."
    cd "$RINGO_DIR"

    # stow aborts mid-tree on the first target it does not own: simulate first.
    if ! run stow -n --restow --no-folding -t "$HOME" home; then
        echo "XXX [ERROR] Stow would refuse to replace files already in \$HOME (listed above)." >&2
        echo "    Nothing was changed. Move each one aside and re-run:" >&2
        echo "      mv <file> <file>.before-ringo" >&2
        echo "    Keep your version instead? Re-run the installer without the niri" >&2
        echo "    and ringo-shell configs, then copy in only what you want." >&2
        exit 1
    fi

    # Settings writes to config.jsonc, so it is the user's own file and not a link into
    # the repo. An older install has the link: put the settings it leads to in its place.
    SHELL_CONFIG="$HOME/.config/ringo-shell/config.jsonc"
    if [ -L "$SHELL_CONFIG" ] && [ -f "$SHELL_CONFIG" ]; then
        run mv -f "$(readlink -f "$SHELL_CONFIG")" "$SHELL_CONFIG"
    fi

    if run stow --restow --no-folding -t "$HOME" home; then
        report ":: Stow deployment complete."
        if [ ! -e "$SHELL_CONFIG" ]; then
            run rm -f "$SHELL_CONFIG" # a link whose target is gone
            run cp "$RINGO_DIR/config.example.jsonc" "$SHELL_CONFIG"
        fi

        # qt6ct expands ~ and $HOME in this path; warn only about a stale
        # absolute path that would break under another user.
        QT6CT_CONF="$HOME/.config/qt6ct/qt6ct.conf"
        if [ -f "$QT6CT_CONF" ] &&
           grep -q '^color_scheme_path=' "$QT6CT_CONF" &&
           ! grep -Fqx 'color_scheme_path=~/.cache/wal/qt6ct-colors.conf' "$QT6CT_CONF" &&
           ! grep -Fqx "color_scheme_path=\$HOME/.cache/wal/qt6ct-colors.conf" "$QT6CT_CONF"; then
            echo "!!! qt6ct.conf has a non-portable color_scheme_path." >&2
            echo "    Set color_scheme_path=~/.cache/wal/qt6ct-colors.conf in $QT6CT_CONF." >&2
        fi
    else
        echo "XXX [ERROR] Stow deployment failed." >&2
        exit 1
    fi
else
    echo ":: Skipping dotfiles deployment."
fi

if ! command -v fish > /dev/null 2>&1; then
    if [ "$PROFILE" = full ]; then
        if ask "===> Fish shell not found. Install now?"; then
            run yay -S --needed --noconfirm fish
        fi
    else
        echo ":: [core] Skipping fish installation."
    fi
fi

# an icon or cursor theme chosen in Settings stays
picked() {
    grep -Eqs "^[[:space:]]*\"$1\"[[:space:]]*:[[:space:]]*\"[^\"]" "$HOME/.config/ringo-shell/config.jsonc"
}

if command -v gsettings > /dev/null 2>&1; then
    if ask "===> Apply GTK theme settings?"; then
        run gsettings set org.gnome.desktop.interface color-scheme "prefer-dark"
        run gsettings set org.gnome.desktop.interface gtk-theme "Ringo"
        picked iconTheme || run gsettings set org.gnome.desktop.interface icon-theme "Reversal-Ringo"
        picked cursorTheme || run gsettings set org.gnome.desktop.interface cursor-theme "Bibata-Modern-Amber"
        run gsettings set org.gnome.desktop.interface font-name "Maple Mono NF 16"
        run gsettings set org.gnome.desktop.interface monospace-font-name "Maple Mono NF 16"
        report ":: GTK settings applied."
    fi
fi

# Bibata-Modern-Amber alone: the bibata-cursor-theme package carries every variant, 320 MB.
CURSOR_DIR="$HOME/.local/share/icons/Bibata-Modern-Amber"
if [ -d "$CURSOR_DIR" ]; then
    echo ":: Bibata-Modern-Amber already installed in $CURSOR_DIR."
elif ask "===> Install the Bibata-Modern-Amber cursor (2 MB download)?"; then
    if run mkdir -p "${CURSOR_DIR%/*}" && run sh -c 'archive=$(mktemp) && curl -fsSL "$1" -o "$archive" && tar -xJf "$archive" -C "$2" Bibata-Modern-Amber; status=$?; rm -f "$archive"; exit $status' sh \
        https://github.com/ful1e5/Bibata_Cursor/releases/latest/download/Bibata-Modern-Amber.tar.xz "${CURSOR_DIR%/*}"; then
        report ":: Bibata-Modern-Amber installed in $CURSOR_DIR."
    else
        echo "XXX [ERROR] Bibata-Modern-Amber was not downloaded: the cursor falls back to the default. Run this again later." >&2
    fi
fi

# The shell, foot and the GTK defaults all name the Maple Mono NF family, so an
# install without it would silently fall back to whatever fontconfig happens to
# have. It is not packaged for pacman: fetch the upstream release zip into
# ~/.local/share/fonts, the same way the other desktop configs install it.
# Not gated on --profile: every profile needs the font to render correctly.
if ask "===> Install the Maple Mono NF font (~20 MB download)?"; then
    MAPLE_FONT_DIR="$HOME/.local/share/fonts/maple-mono-nf"
    MAPLE_ASSET="MapleMono-NF-unhinted.zip"
    MAPLE_ZIP=""
    MAPLE_API="https://api.github.com/repos/subframe7536/Maple-font/releases/latest"
    MAPLE_JQ=".assets[] | select(.name == \"$MAPLE_ASSET\") | .browser_download_url"

    maple_hint() {
        echo "    Install the $MAPLE_ASSET release into $MAPLE_FONT_DIR and run fc-cache -f." >&2
    }

    if [ -f "$MAPLE_FONT_DIR/MapleMono-NF-Regular.ttf" ]; then
        echo ":: Maple Mono NF already installed in $MAPLE_FONT_DIR."
    elif command -v fc-list > /dev/null 2>&1 && fc-list :family 2> /dev/null | grep -q "Maple Mono NF"; then
        echo ":: Maple Mono NF already installed (found by fc-list)."
    else
        # The asset URL only exists behind the release API, so the query cannot
        # be a plain run() step: --dry-run prints it with the rest of the plan
        # instead of executing it, which keeps a dry run off the network.
        maple_url=""
        if [ "$DRY_RUN" -eq 1 ]; then
            echo "[dry-run] curl -fsSL \"$MAPLE_API\" | jq -r '$MAPLE_JQ'"
            maple_url="<$MAPLE_ASSET url from the API>"
        elif ! command -v curl > /dev/null 2>&1 ||
             ! command -v jq > /dev/null 2>&1 ||
             ! command -v unzip > /dev/null 2>&1; then
            echo "XXX [ERROR] Maple Mono NF needs curl, jq and unzip to download." >&2
            maple_hint
        else
            maple_url="$(curl -fsSL "$MAPLE_API" | jq -r "$MAPLE_JQ")" || maple_url=""
            if [ -z "$maple_url" ] || [ "$maple_url" = "null" ]; then
                maple_url=""
                echo "XXX [ERROR] No $MAPLE_ASSET asset in the latest Maple-font release." >&2
                maple_hint
            fi
        fi

        if [ -n "$maple_url" ]; then
            if [ "$DRY_RUN" -eq 1 ]; then
                MAPLE_ZIP="/tmp/$MAPLE_ASSET"
            else
                MAPLE_ZIP="$(mktemp "${TMPDIR:-/tmp}/ringo-maple.XXXXXX.zip")" || exit 1
            fi
            # Download first, then create the font directory: a failed download
            # must not leave an empty directory behind.
            if run curl -fsSL "$maple_url" -o "$MAPLE_ZIP" &&
                run mkdir -p "$MAPLE_FONT_DIR" &&
                run unzip -o -q "$MAPLE_ZIP" -d "$MAPLE_FONT_DIR"; then
                run rm -f "$MAPLE_ZIP"
                if run fc-cache -f; then
                    report ":: Maple Mono NF installed in $MAPLE_FONT_DIR."
                else
                    echo "!!! fc-cache failed; run 'fc-cache -f' once fontconfig is available."
                fi
            else
                run rm -f "$MAPLE_ZIP"
                echo "XXX [ERROR] Downloading or extracting $MAPLE_ASSET failed." >&2
                maple_hint
            fi
        fi
    fi
else
    echo ":: Skipping Maple Mono NF installation."
fi

if [ "$PROFILE" = full ]; then
    if ask "===> Install YuzuFox (Firefox settings for every profile on this machine, from the AUR)?"; then
        run yay -S --needed --noconfirm yuzufox-git || echo "XXX [ERROR] YuzuFox was not installed; the rest goes on." >&2
    fi

    if { [ "$DRY_RUN" -eq 1 ] || command -v pywalfox > /dev/null 2>&1; } &&
        ask "===> Let pywalfox recolour Firefox with the wallpaper (registers its native host)?"; then
        # it registers under ~/.mozilla only; a Firefox with XDG folders reads ~/.config/mozilla
        if run pywalfox install && run mkdir -p "$HOME/.config/mozilla/native-messaging-hosts" &&
            run ln -sfn "$HOME/.mozilla/native-messaging-hosts/pywalfox.json" "$HOME/.config/mozilla/native-messaging-hosts/pywalfox.json"; then
            report ":: pywalfox registered: install the Pywalfox add-on in Firefox, then restart Firefox once."
        else
            echo "XXX [ERROR] pywalfox was not registered; the rest goes on." >&2
        fi
    fi

    # a link this installer or Loom's made can be replaced; anything else is the user's
    made_by_us() {
        case "$(readlink "$1")" in
            "$RINGO_DIR"/firefox/* | */Ringo/firefox/* | */Loom/firefox/*) return 0 ;;
        esac
        return 1
    }

    if ask "===> Link Ringo's Firefox theme into every Firefox profile?"; then
        linked=0
        for base in "$HOME/.mozilla/firefox" "$HOME/.config/mozilla/firefox"; do
            [ -f "$base/profiles.ini" ] || continue
            while IFS= read -r profile; do
                case "$profile" in /*) ;; *) profile="$base/$profile" ;; esac
                [ -d "$profile" ] || continue
                linked=$((linked + 1))
                for file in chrome/userChrome.css chrome/userContent.css user.js; do
                    target="$profile/$file"
                    if { [ -e "$target" ] || [ -L "$target" ]; } && ! made_by_us "$target"; then
                        if [ "$file" = user.js ]; then
                            echo ":: $target is your own: add the prefs of $RINGO_DIR/firefox/user.js to it."
                            continue
                        fi
                        # numbered: an older .bak is kept too
                        run mv --backup=numbered "$target" "$target.bak" || continue
                    fi
                    run mkdir -p "${target%/*}" && run ln -sfn "$RINGO_DIR/firefox/$file" "$target" ||
                        echo "XXX [ERROR] $target was not linked; the rest goes on." >&2
                done
            done <<EOF
$(sed -n 's/^Path=//p' "$base/profiles.ini")
EOF
        done
        if [ "$linked" -gt 0 ]; then
            report ":: Firefox theme linked into $linked profile(s): restart Firefox."
        else
            echo ":: No Firefox profile yet: start Firefox once, then run this installer again."
        fi
    fi
fi

if ask "===> Enable system services (NetworkManager, bluetooth, ly)?"; then
    enable_svc() {
        svc="$1"
        if systemctl is-enabled "$svc" > /dev/null 2>&1; then
            echo ":: $svc already enabled."
            return
        fi
        if systemctl list-unit-files "$svc" > /dev/null 2>&1; then
            if run sudo systemctl enable --now "$svc"; then
                report ":: Enabled $svc"
            else
                echo "!!! Could not enable $svc. Try later: sudo systemctl enable --now $svc" >&2
            fi
        else
            echo "!!! $svc not found (package may not be installed). Skipping."
        fi
    }

    enable_svc "NetworkManager"
    enable_svc "bluetooth"

    # ly@.service is a template; only "ly@.service" matches an installed unit file.
    # Use tty2 and free it: ly@tty1 conflicts with the default getty@tty1 console.
    if systemctl list-unit-files "ly@.service" > /dev/null 2>&1; then
        if run sudo systemctl enable ly@tty2.service; then
            run sudo systemctl disable getty@tty2.service 2>/dev/null || true
            report ":: ly display manager enabled on tty2 (getty@tty2 disabled, getty@tty1 kept)."
        fi
    else
        echo "!!! ly not installed. Skipping display manager setup."
    fi
fi

if command -v xdg-mime > /dev/null 2>&1 && command -v thunar > /dev/null 2>&1; then
    run xdg-mime default thunar.desktop inode/directory
    report ":: Default file manager: thunar"
fi

# An app that is not installed is skipped. Pictures keep what the system picks: pkg.txt has no viewer for them.
if command -v xdg-mime > /dev/null 2>&1 &&
    ask "===> Open video and music with mpv, archives with File Roller, PDFs and mail links with Firefox?"; then
    set_default() {
        [ ! -f "${RINGO_APPS_DIR:-/usr/share/applications}/$1" ] || run xdg-mime default "$@" ||
            echo "!!! $1 was not made a default app; the rest goes on." >&2
    }
    set_default mpv.desktop video/mp4 video/x-matroska video/webm audio/mpeg audio/flac audio/ogg
    set_default org.gnome.FileRoller.desktop application/zip application/x-7z-compressed application/x-tar
    set_default firefox.desktop application/pdf x-scheme-handler/mailto
    report ":: Default apps set; Settings > Apps changes them."
fi

# The menu is still behind the ... button. xfconf needs a session bus, which an install from a tty does not have.
if command -v thunar > /dev/null 2>&1 && command -v xfconf-query > /dev/null 2>&1 &&
    ask "===> Set Thunar to Ringo's look (no menu bar or status bar, the path as buttons, plain sidebar icons)?"; then
    bus=""
    [ -n "${DBUS_SESSION_BUS_ADDRESS:-}" ] || bus="dbus-run-session --"
    # shellcheck disable=SC2086 # no bus is no word
    if run $bus sh -ec 'while [ "$#" -gt 0 ]; do xfconf-query -c thunar -p "$1" -n -t "$2" -s "$3"; shift 3; done' sh \
        /last-menubar-visible bool false \
        /last-statusbar-visible bool false \
        /misc-symbolic-icons-in-sidepane bool true \
        /last-location-bar string ThunarLocationButtons \
        /shortcuts-icon-size string THUNAR_ICON_SIZE_16; then
        report ":: Thunar set."
    else
        echo "!!! Thunar was not set; the rest goes on." >&2
    fi
fi

# dux-qt-runtime is only a library: this is the command that runs it.
echo ":: Building ~/.local/bin/qs..."
run mkdir -p "$HOME/.local/bin"
if ! printf '%s\n' '#include <dux-qt-runtime/dux_qt_runtime.h>' \
        'int main(int argc, char **argv) { return dqr_main(argc, argv); }' |
        run cc -O2 -x c - -o "$HOME/.local/bin/qs" -ldux-qt-runtime; then
    echo "XXX [ERROR] qs was not built: install dux-qt-runtime and gcc, then run this again." >&2
    exit 1
fi

report ":: Done. Launch the shell with 'ringo-shell'."

echo ""
