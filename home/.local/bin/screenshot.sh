#!/bin/sh
# Print: slurp picks the region, grim takes it and satty draws on it; a screen or a window is saved at once.
#   screenshot.sh region|screen|window [<delay> png|jpeg <pointer> <copy> <notify> <folder> <name>]
# niri.js writes the binds with all of them once Settings > Capture changed something.
set -u
what=$1 delay=${2:-0} format=${3:-png} pointer=${4:-true} copy=${5:-true} notify=${6:-true}
folder=${7:-"~/Pictures/Screenshots"} name=${8:-screenshot_%Y-%m-%d_%H-%M-%S}

# niri takes a window whole, also where another one covers it, but has no delay and no JPEG, and always copies
if [ "$what$delay$format$copy" = window0pngtrue ]; then
    exec niri msg action screenshot-window --show-pointer "$pointer" --send-notification "$notify"
fi

note() { # icon, title, body
    "$HOME/.local/bin/ringo-shell" call notify post "$2" "$3" "$1" 1 > /dev/null 2>&1 || notify-send -a Ringo -i "$1" "$2" "$3"
}
fail() { note dialog-error "No screenshot" "$1"; exit 1; }

set --
if [ "$what" = region ]; then
    area=$(slurp) || exit 0 # Esc cancels
    # slurp's own shade has to leave the screen first
    sleep 0.1
    set -- -g "$area"
    # until it is moved, the pointer is on the corner where the region was let go
    [ "$delay" != 0 ] || pointer=false
fi
sleep "$delay"
case $what in
    screen) set -- -o "$(niri msg --json focused-output | jq -r .name)" ;;
    window)
        area=$(niri msg --json workspaces | jq -r --argjson w "$(niri msg --json focused-window)" --argjson o "$(niri msg --json outputs)" '
            .[] | select(.id == $w.workspace_id) | $o[.output].logical as $at | $w.layout |
            [$at.x + .tile_pos_in_workspace_view[0] + .window_offset_in_tile[0], $at.y + .tile_pos_in_workspace_view[1] + .window_offset_in_tile[1]]
            + .window_size | map(round) | "\(.[0]),\(.[1]) \(.[2])x\(.[3])"' 2> /dev/null)
        [ -n "$area" ] || fail "No focused window"
        set -- -g "$area" ;;
esac
[ "$pointer" = false ] || set -- "$@" -c

shot=$(mktemp --suffix=.png) || exit 1
trap 'rm -f "$shot"' EXIT
grim "$@" "$shot" || fail "grim could not read the screen"
if [ "$what" = region ]; then
    # Enter, Ctrl+C and Ctrl+S write the picture back and go on below; Esc leaves it unwritten. Without satty the plain one stays
    edited=$shot.edited.png
    trap 'rm -f "$shot" "$edited"' EXIT
    if satty --filename "$shot" --output-filename "$edited" --early-exit all --initial-tool arrow --disable-notifications \
        --copy-command wl-copy --save-after-copy --actions-on-enter save-to-file,exit --actions-on-escape exit; then
        [ -s "$edited" ] || exit 0
        mv "$edited" "$shot"
    fi
fi
# as PNG whatever the file is: few apps paste a JPEG
[ "$copy" = false ] || wl-copy --type image/png < "$shot"

case $folder in \~ | \~/*) folder=$HOME${folder#"~"} ;; esac
mkdir -p "$folder"
file="$folder/$(date +"$name")"
if [ "$format" = jpeg ]; then
    file=$file.jpg
    magick "$shot" -quality 92 "$file" || fail "magick could not write $file"
else
    file=$file.png
    cp "$shot" "$file" || fail "$file was not written"
fi
[ "$notify" = false ] || note "$file" "Screenshot saved" "${file##*/}"
