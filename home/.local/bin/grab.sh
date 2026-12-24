#!/bin/sh
# Screen and clipboard tools the launcher lists:
#   text                 a region's text (tesseract, English and Vietnamese) into the clipboard
#   qr                   a QR code in a region into the clipboard
#   show                 the clipboard as a QR code
#   link [url]           the link, magnet or .torrent (else the clipboard's) in anpan; video when anpan is missing
#   video | audio [url]  the link (else the clipboard's), with yt-dlp, into ~/Downloads
#   send [file...]       files (picked when none are given) to another computer with croc
set -u
shell="$HOME/.local/bin/ringo-shell"
note() { "$shell" call notify post "$2" "${3:-}" "$1" 1 >/dev/null 2>&1 || notify-send -a Ringo -i "$1" "$2" "${3:-}"; }
clip() { printf '%s' "$1" | wl-copy; }
need() { command -v "$1" >/dev/null || { note dialog-error "$1 is not installed" "sudo pacman -S $2"; exit 1; }; }
copied() { wl-paste --no-newline --type text 2>/dev/null | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//'; }

# a region picked with slurp into a temporary png; Esc leaves nothing
region() {
    need slurp slurp
    f=$(mktemp --suffix=.png) || exit 1
    trap 'rm -f "$f"' EXIT
    area=$(slurp) || exit 0
    # slurp's own shade has to leave the screen first
    sleep 0.1
    grim -g "$area" "$f" || { note dialog-error "No picture of the screen"; exit 1; }
}

case "${1:-}" in
text)
    need tesseract "tesseract tesseract-data-eng tesseract-data-vie"
    region
    t=$(tesseract "$f" - -l eng+vie 2>/dev/null | sed -e 's/[[:space:]]*$//' | sed -e '/./,$!d')
    [ -n "$t" ] || { note dialog-information "No text found"; exit 0; }
    clip "$t"
    note edit-copy "Text copied" "$(printf '%s' "$t" | head -n 3)"
    ;;
qr)
    need zbarimg zbar
    region
    t=$(zbarimg -q --raw "$f" 2>/dev/null)
    [ -n "$t" ] || { note dialog-information "No QR code found"; exit 0; }
    clip "$t"
    note edit-copy "QR code copied" "$t"
    ;;
show)
    "$shell" call qr clipboard
    ;;
link)
    url=${2:-$(copied)}
    command -v anpan >/dev/null || exec "$0" video "$url"
    # anything else opens anpan's own search
    case "$url" in
        http://* | https://* | magnet:\?* | *.torrent | *.torrent\?*) set -- anpan -- "$url" ;;
        *) set -- anpan ;;
    esac
    exec foot -a anpan "$@"
    ;;
video | audio)
    need yt-dlp yt-dlp
    url=${2:-$(copied)}
    kind=$1
    case "$url" in
        http://* | https://*) ;;
        *) note dialog-warning "No link in the clipboard" "Copy a video or music link first."; exit 1 ;;
    esac
    mkdir -p "$HOME/Downloads"
    note folder-download "Downloading $kind" "$url"
    if [ "$kind" = audio ]; then set -- -x --audio-format mp3; else set -- -f "bv*+ba/b"; fi
    if out=$(yt-dlp --no-playlist --print after_move:filepath -o "$HOME/Downloads/%(title)s.%(ext)s" "$@" -- "$url" 2>&1); then
        note folder-download "Downloaded" "$(printf '%s' "$out" | tail -n 1)"
    else
        note dialog-error "Download failed" "$(printf '%s' "$out" | tail -n 1)"
        exit 1
    fi
    ;;
send)
    shift
    need croc croc
    if [ $# -eq 0 ]; then
        picked=$(zenity --file-selection --multiple --separator='
' --title="Send with croc") || exit 0
        # one path a line: split on newlines only, no globbing
        set -f
        old=$IFS
        IFS='
'
        # shellcheck disable=SC2086
        set -- $picked
        IFS=$old
        set +f
    fi
    log=$(mktemp) || exit 1
    trap 'rm -f "$log"' EXIT
    croc send "$@" >"$log" 2>&1 &
    pid=$!
    code=
    i=0
    while [ -z "$code" ] && kill -0 "$pid" 2>/dev/null && [ "$i" -lt 150 ]; do
        sleep 0.1
        i=$((i + 1))
        code=$(sed -n 's/.*Code is: *\([^ ]*\).*/\1/p' "$log" | head -n 1)
    done
    [ -n "$code" ] || { note dialog-error "croc did not start" "$(tail -n 1 "$log")"; kill "$pid" 2>/dev/null; exit 1; }
    # croc on Linux and macOS takes the code from the environment, not the command line
    clip "CROC_SECRET=\"$code\" croc"
    "$shell" call qr show "$code" \
        "Sending $# file(s). On the other computer: CROC_SECRET=\"$code\" croc (copied). On Windows: croc $code"
    wait "$pid"
    status=$?
    "$shell" call qr hide
    if [ "$status" -eq 0 ]; then note document-send "Sent" "$*"; else note dialog-error "Not sent" "$(tail -n 1 "$log")"; exit 1; fi
    ;;
*)
    echo "usage: grab.sh text|qr|show|link|video|audio [url]|send [file...]" >&2
    exit 2
    ;;
esac
