#!/bin/sh
# Region screenshots beyond niri's own Print UI:
#   screenshot.sh annotate   select a region, draw on it in satty, save or copy
#   screenshot.sh ocr        select a region, copy its text (Vietnamese + English)

notify() { # summary, body, icon, urgency
    "$HOME/.local/bin/ringo-shell" call notify post "$1" "$2" "$3" "$4" > /dev/null 2>&1 || \
        notify-send -i "$3" "$1" "$2"
}

need() {
    for tool in "$@"; do
        if ! command -v "$tool" > /dev/null 2>&1; then
            notify "Screenshot" "Error: $tool is not installed." dialog-error 2
            exit 1
        fi
    done
}

case "$1" in
    annotate) need grim slurp satty ;;
    ocr) need grim slurp tesseract wl-copy ;;
    *) echo "usage: screenshot.sh annotate|ocr" >&2; exit 2 ;;
esac

# Esc in slurp cancels: nothing to do
REGION=$(slurp) || exit 0

if [ "$1" = annotate ]; then
    DIR="$HOME/Pictures/Screenshots"
    mkdir -p "$DIR"
    grim -g "$REGION" - | satty --filename - --early-exit --copy-command wl-copy \
        --output-filename "$DIR/annotated_$(date +%Y-%m-%d_%H-%M-%S).png"
    exit 0
fi

# vie needs tesseract-data-vie; fall back to English alone without it
LANGS=eng
tesseract --list-langs 2> /dev/null | grep -qx vie && LANGS=vie+eng
TEXT=$(grim -g "$REGION" - | tesseract - - -l "$LANGS" 2> /dev/null)
if [ -z "$(printf '%s' "$TEXT" | tr -d '[:space:]')" ]; then
    notify "Screenshot" "No text found in the selection." dialog-information 1
    exit 0
fi
printf '%s' "$TEXT" | wl-copy
notify "Text copied" "$(printf '%s' "$TEXT" | head -c 120)" edit-copy 1
