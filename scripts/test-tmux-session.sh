#!/bin/sh
# tmux-session.sh with stub tmux, niri and terminal: which session, in which window.
set -eu
script=$(cd "$(dirname "$0")/.." && pwd)/home/.local/bin/tmux-session.sh
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
mkdir "$tmp/bin"
for name in tmux niri foot setsid; do
    printf '#!/bin/sh\necho "%s $*" >> "%s/calls"\n' "$name" "$tmp" > "$tmp/bin/$name"
done
cat >> "$tmp/bin/tmux" <<X
case "\$1" in list-clients) cat "$tmp/clients" ;; esac
X
cat >> "$tmp/bin/niri" <<X
case "\$*" in *windows*) echo '[{"id":7,"pid":$$,"app_id":"foot"}]' ;; esac
X
chmod +x "$tmp/bin/"*
run() { : > "$tmp/calls"; PATH="$tmp/bin:$PATH" sh -c '"$@"' sh "$script" "$1" || true; sleep 0.2; }

: > "$tmp/clients"
run "a.b"
grep -q -- 'attach-session -t =a.b:' "$tmp/calls" || { echo "FAIL: no client: a new terminal"; cat "$tmp/calls"; exit 1; }
echo "tmux session: ok"
