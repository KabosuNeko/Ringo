#!/bin/sh
# Print, once Settings > Capture changed something; niri.js writes the binds that run it:
#   screenshot.sh region|screen|window <delay> png|jpeg <pointer> <copy> <notify> <folder> <name>
# niri takes the picture where it can: it has no delay and no JPEG, and always copies. grim does the rest.
set -u
what=$1 delay=$2 format=$3 pointer=$4 copy=$5 notify=$6 folder=$7 name=$8

if [ "$delay$format$copy" = 0pngtrue ]; then
    case $what in region) action=screenshot ;; *) action=screenshot-$what ;; esac
    exec niri msg action "$action" --show-pointer "$pointer" --send-notification "$notify"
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
