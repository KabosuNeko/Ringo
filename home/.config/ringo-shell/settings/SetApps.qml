import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import "../mimeapps.js" as Mime
import qs

// Default apps: ~/.config/mimeapps.list [Default Applications], read and written in place (other sections kept).
// Startup: the XDG autostart entries systemd runs with the niri session. Turning one off writes
// ~/.config/autostart/<file> with Hidden=true (a copy of the system entry when needed).
ColumnLayout {
  id: page
  readonly property var apps: DesktopEntries.applications.values.filter(a => !a.noDisplay)
    .sort((a, b) => a.name.localeCompare(b.name)).map(a => ({ value: a.id + ".desktop", label: a.name }))
  property var entries: []
  spacing: 10

  Section { text: "Default apps" }
  Setting {
    label: "Terminal"
    hint: "Super+Return, the launcher's projects and terminal apps; the scratchpad stays foot"
    Select {
      id: terms
      property var found: []
      options: [...new Set(found.concat([Config.s.defaultTerminal]))]
      current: Config.s.defaultTerminal
      onPicked: v => Config.set("defaultTerminal", v)
    }
  }
  Process {
    running: true
    command: ["sh", "-c", 'for t in foot kitty alacritty wezterm ghostty xterm; do command -v "$t" >/dev/null && echo "$t"; done; true']
    stdout: StdioCollector { onStreamFinished: terms.found = text.split("\n").filter(t => t !== "") }
  }
  FileView {
    id: list
    path: Quickshell.env("HOME") + "/.config/mimeapps.list"
    watchChanges: true
    onFileChanged: { reload(); resolved.running = true }
    onSaved: resolved.running = true
    printErrors: false
  }
  // what xdg-open really uses: ~/.config/mimeapps.list may say nothing while another list (the distribution's,
  // ~/.local/share/applications) or the desktop cache picks an app; a choice here goes in front of them all
  // and the apps each type lists as able to open it: one hidden from menus (NoDisplay, like feh) is still offered
  // on the rows it handles, never on the others
  property var actual: ({})
  property var handlers: ({})
  function optionsFor(mime) {
    const own = handlers[mime] ?? []
    // DesktopEntries.applications leaves hidden ones out: byId still finds them
    const hidden = own.filter(id => !apps.some(a => a.value === id)).map(id => ({ value: id, label: DesktopEntries.byId(id.replace(/\.desktop$/, ""))?.name ?? id }))
    return apps.concat(hidden).sort((a, b) => a.label.localeCompare(b.label))
  }
  Process {
    id: resolved
    running: true
    command: ["sh", "-c", 'for m; do printf "%s\\t%s\\t%s\\n" "$m" "$(xdg-mime query default "$m" 2>/dev/null)" '
      + '"$(grep -lsE "^MimeType=(.*;)?$m(;|$)" "$HOME/.local/share/applications"/*.desktop /usr/share/applications/*.desktop | sed "s|.*/||" | tr "\\n" " ")"; done', "sh",
      "x-scheme-handler/https", "inode/directory", "text/plain", "image/png", "video/mp4", "audio/mpeg", "application/pdf",
      "application/zip", "x-scheme-handler/mailto"]
    stdout: StdioCollector {
      onStreamFinished: {
        const rows = text.split("\n").filter(l => l.includes("\t")).map(l => l.split("\t"))
        page.actual = rows.reduce((o, r) => (o[r[0]] = r[1], o), {})
        page.handlers = rows.reduce((o, r) => (o[r[0]] = (r[2] ?? "").split(" ").filter(id => id !== ""), o), {})
      }
    }
  }

  Repeater {
    model: [
      { name: "Web browser", mimes: ["x-scheme-handler/https", "x-scheme-handler/http", "text/html"] },
      { name: "File manager", mimes: ["inode/directory"] },
      { name: "Text editor", mimes: ["text/plain"] },
      { name: "Images", mimes: ["image/png", "image/jpeg", "image/gif", "image/webp"] },
      { name: "Video", mimes: ["video/mp4", "video/x-matroska", "video/webm"] },
      { name: "Music", mimes: ["audio/mpeg", "audio/flac", "audio/ogg"] },
      { name: "PDF", mimes: ["application/pdf"] },
      { name: "Archives", mimes: ["application/zip", "application/x-7z-compressed", "application/x-tar"] },
      { name: "Email", mimes: ["x-scheme-handler/mailto"] }
    ]
    Setting {
      id: row
      required property var modelData
      label: modelData.name
      Select {
        options: page.optionsFor(row.modelData.mimes[0])
        // xdg-mime's answer: it skips a choice in mimeapps.list whose app is gone
        current: page.actual[row.modelData.mimes[0]] || Mime.defaultFor(list.text(), row.modelData.mimes[0])
        placeholder: "Not set"
        onPicked: v => list.setText(Mime.setDefaults(list.text(), row.modelData.mimes, v))
      }
    }
  }

  Section { text: "Startup" }
  Process {
    id: listing
    running: true
    command: ["sh", "-c", `user=\${XDG_CONFIG_HOME:-$HOME/.config}/autostart
      key() { sed -n "s/^$1=//p" "$2" | head -n1; }
      for f in "$user"/*.desktop /etc/xdg/autostart/*.desktop; do
        [ -f "$f" ] || continue
        base=\${f##*/}
        [ "$f" = "$user/$base" ] || [ ! -f "$user/$base" ] || continue
        only=$(key OnlyShowIn "$f"); case ";$only;" in ";;" | *";niri;"*) ;; *) continue ;; esac
        case ";$(key NotShowIn "$f");" in *";niri;"*) continue ;; esac
        [ "$(key Hidden "$f")" = true ] && on=false || on=true
        printf '%s\\t%s\\t%s\\n' "$base" "$(key Name "$f")" "$on"
      done`]
    stdout: StdioCollector {
      onStreamFinished: page.entries = text.split("\n").map(l => l.split("\t")).filter(f => f.length === 3)
        .map(f => ({ file: f[0], name: f[1] || f[0], on: f[2] === "true" }))
    }
  }
  Process { id: change; onExited: listing.running = true }

  function set(file, on) {
    // in [Desktop Entry]: the file may end in the section of an action
    change.command = ["sh", "-c", `u="\${XDG_CONFIG_HOME:-$HOME/.config}/autostart"; mkdir -p "$u"; f="$u/$1"
      [ -f "$f" ] || cp "/etc/xdg/autostart/$1" "$f" || exit 1
      sed -i "/^Hidden=/d; /^\\[Desktop Entry\\]/a Hidden=$2" "$f"`,
      "sh", file, on ? "false" : "true"]
    change.running = true
  }
  function add(name, cmd) {
    const file = name.toLowerCase().replace(/[^a-z0-9]+/g, "-") + ".desktop"
    if (page.entries.some(e => e.file === file)) return false
    change.command = ["sh", "-c", 'u="${XDG_CONFIG_HOME:-$HOME/.config}/autostart"; mkdir -p "$u"; '
      + '[ -e "$u/$1" ] && exit 1; printf "[Desktop Entry]\\nType=Application\\nName=%s\\nExec=%s\\n" "$2" "$3" > "$u/$1"', "sh", file, name, cmd]
    change.running = true
    return true
  }

  T { Layout.fillWidth: true; text: "From the next login; niri's own startup programs are in ~/.config/niri/autostart.kdl"; color: Theme.fg4; size: -2 }
  Repeater {
    model: page.entries
    Setting {
      id: row
      required property var modelData
      label: modelData.name
      hint: modelData.file
      Toggle { checked: row.modelData.on; onToggled: c => page.set(row.modelData.file, c) }
    }
  }

  Section { text: "Add a command" }
  RowLayout {
    spacing: 8
    Field { id: newName; implicitWidth: 150; placeholder: "Name" }
    Field { id: newCmd; Layout.fillWidth: true; placeholder: "Command" }
    Button {
      text: "Add"
      onClicked: {
        const n = newName.value.trim(), c = newCmd.value.trim()
        if (n === "" || c === "") return
        // a name already listed: keep what was typed, so it can be renamed
        if (!page.add(n, c)) return
        newName.clear()
        newCmd.clear()
      }
    }
  }
  Item { Layout.fillHeight: true }
}
