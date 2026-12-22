#!/bin/sh
# wl-paste --watch runs this for every copy. While the shell's pause flag exists the
# copy is read and dropped; the flag is in the runtime directory, so a logout ends it.
if [ -e "${XDG_RUNTIME_DIR:-/tmp}/ringo-clipboard-paused" ]; then
    exec cat > /dev/null
fi
exec cliphist -max-items 200 store # cliphist ignores options after the command
