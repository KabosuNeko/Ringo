#!/bin/sh
# Shows a tmux session: in the terminal that already runs tmux, else in a new one.
# Usage: tmux-session.sh <session> [terminal]
set -u

target="=$1:" # exact name; the colon keeps a dot in it from naming a pane
terminal=${2:-foot}
windows=$(niri msg --json windows 2>/dev/null) || windows='[]'

# the window belongs to an ancestor of the tmux client: terminal > shell > tmux
window_of() {
    pid=$1
    while [ "${pid:-0}" -gt 1 ]; do
        id=$(printf '%s' "$windows" | jq --argjson pid "$pid" \
            'first(.[] | select(.pid == $pid and .app_id != "foot-scratchpad") | .id)')
        [ -n "$id" ] && { echo "$id"; return; }
        pid=$(ps -o ppid= -p "$pid" | tr -d ' ')
    done
    return 1
}

# most recently used client first; one without a window (ssh, scratchpad) is left alone
tmux list-clients -F '#{client_activity} #{client_pid} #{client_tty}' 2>/dev/null | sort -rn | {
    while read -r _ pid tty; do
        id=$(window_of "$pid") || continue
        tmux switch-client -c "$tty" -t "$target" || continue
        niri msg action focus-window --id "$id"
        exit
    done
    exec "$terminal" -e tmux attach-session -t "$target"
}
