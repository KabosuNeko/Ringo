import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs

// About this machine, time and name (timedatectl/hostnamectl: polkit asks for the password), health checks
ColumnLayout {
  id: page
  property var zones: []
  property string zone: ""
  property bool ntp: false
  property string host: ""
  property string locale: ""
  spacing: 10

  Component.onCompleted: health.running = true

  Process {
    id: read
    running: true
    command: ["sh", "-c", 'echo "zone=$(timedatectl show -p Timezone --value)"; echo "ntp=$(timedatectl show -p NTP --value)"; '
      + 'echo "host=$(hostnamectl hostname 2>/dev/null || cat /etc/hostname)"; echo "locale=$(localectl status | sed -n "s/.*LANG=//p" | head -n1)"']
    stdout: StdioCollector {
      onStreamFinished: {
        for (const l of text.split("\n")) {
          const i = l.indexOf("=")
          if (i < 0) continue
          const k = l.slice(0, i), v = l.slice(i + 1)
          if (k === "zone") page.zone = v
          else if (k === "ntp") page.ntp = v === "yes"
          else if (k === "host") page.host = v
          else if (k === "locale") page.locale = v
        }
      }
    }
  }
  Process {
    running: true
    command: ["timedatectl", "list-timezones"]
    stdout: StdioCollector { onStreamFinished: page.zones = text.split("\n").filter(z => z !== "") }
  }
  // polkit prompts in the island; reread whatever the outcome
  Process { id: change; onExited: read.running = true }
  function run(cmd) { change.command = cmd; change.running = true }

  // what this machine is
  property var about: []
  Process {
    running: true
    command: ["sh", "-c", `. /etc/os-release; echo "System	$PRETTY_NAME"; echo "Kernel	$(uname -r)"; echo "niri	$(niri --version 2>/dev/null | cut -d' ' -f2-)"
      echo "Processor	$(sed -n 's/^model name.*: //p' /proc/cpuinfo | head -n1)"
      echo "Memory	$(free -h --si | awk 'NR==2 {print $3 " of " $2 " used"}')"; echo "Disk	$(df -h --si / | awk 'NR==2 {print $3 " of " $2 " used"}')"
      echo "Packages	$(pacman -Qq | wc -l)"`]
    stdout: StdioCollector { onStreamFinished: page.about = text.split("\n").filter(l => l).map(l => l.split("\t")) }
  }
  GridLayout {
    columns: 2
    columnSpacing: 24
    rowSpacing: 4
    Repeater {
      model: page.about.reduce((all, row) => all.concat(row), [])
      T { required property var modelData; required property int index; text: modelData; color: index % 2 ? Theme.fg : Theme.fg4 }
    }
  }

  Section { text: "Time and name" }
  Setting {
    label: "Time zone"
    Select { options: page.zones; current: page.zone; onPicked: v => page.run(["timedatectl", "set-timezone", v]) }
  }
  Setting {
    label: "Set time automatically"
    hint: "NTP through systemd-timesyncd"
    Toggle { checked: page.ntp; onToggled: c => page.run(["timedatectl", "set-ntp", c ? "true" : "false"]) }
  }
  Setting {
    label: "Computer name"
    hint: "Applied on Enter; asks for the admin password"
    Field { enterOnly: true; text: page.host; onAccepted: t => { if (/^[A-Za-z0-9-]{1,63}$/.test(t)) page.run(["hostnamectl", "hostname", t]) } }
  }
  Setting {
    label: "Language"
    hint: "Set with localectl set-locale after enabling it in /etc/locale.gen (root)"
    T { text: page.locale || "unknown" }
  }

  // what can go: old package versions, packages nothing needs, the trash, yay's build cache
  QtObject {
    id: clean
    property var sizes: ["", "", ""]
    property var orphans: []
  }
  Process {
    id: measure
    running: true
    command: ["sh", "-c", 'printf "%s\\t%s\\t%s\\n" "$(paccache -d -k1 2>/dev/null | sed -n "s/.*disk space saved: \\(.*\\))/\\1/p")" '
      + '"$(du -sh "$HOME/.local/share/Trash" 2>/dev/null | cut -f1)" "$(du -sh "$HOME/.cache/yay" 2>/dev/null | cut -f1)"; pacman -Qdtq 2>/dev/null']
    stdout: StdioCollector {
      onStreamFinished: {
        const l = text.split("\n")
        clean.sizes = l[0].split("\t")
        clean.orphans = l.slice(1).filter(x => x !== "")
      }
    }
  }
  Process { id: cleaner; onExited: measure.running = true }

  Section { text: "Backup" }
  Setting {
    label: "Settings file"
    hint: backup.status || "Every setting as one file, to keep or carry to another machine; import replaces them all"
    RowLayout {
      spacing: 6
      Field { id: backupPath; text: "~/ringo-settings.jsonc" }
      Button { text: "Export"; onClicked: backup.start(false) }
      ConfirmButton { label: "Import"; onConfirmed: backup.start(true) }
    }
  }
  Process {
    id: backup
    property string status: ""
    property bool importing: false
    function start(importing: bool): void {
      if (running) return
      backup.importing = importing
      const file = WallpaperController.expand(backupPath.value.trim())
      if (importing) exec(["cat", "--", file])
      else exec(["cp", "--", Quickshell.env("HOME") + "/.config/ringo-shell/config.jsonc", file])
    }
    stdout: StdioCollector { id: imported }
    stderr: StdioCollector { id: backupError }
    onExited: code => {
      if (code !== 0) status = backupError.text.trim()
      else if (!importing) status = "Saved to " + backupPath.value
      else status = Config.restore(imported.text) ? "Loaded from " + backupPath.value : "Not a Ringo settings file: nothing changed"
    }
  }
  Setting {
    label: "By hand"
    hint: "~/.config/ringo-shell/config.jsonc, applied as it is saved"
    Button { text: "Edit"; onClicked: Quickshell.execDetached([Config.s.defaultTerminal, "-e", "sh", "-c", 'exec ${EDITOR:-nvim} "$HOME/.config/ringo-shell/config.jsonc"']) }
  }

  Section { text: "Clean up" }
  Setting {
    label: "Package cache"
    hint: clean.sizes[0] ? "Old versions of installed packages and every uninstalled one: " + clean.sizes[0] + " to free (paccache)" : "Nothing to free"
    Button { text: "Clean"; enabled: !!clean.sizes[0]; onClicked: cleaner.exec(["pkexec", "sh", "-c", "paccache -rk1; paccache -ruk0"]) }
  }
  Setting {
    label: "Unused packages"
    hint: clean.orphans.length === 0 ? "None: every dependency is still needed" : clean.orphans.length + " installed as dependencies that nothing needs now: " + clean.orphans.join(", ")
    ConfirmButton {
      label: "Remove"
      enabled: clean.orphans.length > 0
      onConfirmed: cleaner.exec(["pkexec", "pacman", "-Rns", "--noconfirm"].concat(clean.orphans))
    }
  }
  Setting {
    label: "Trash"
    hint: clean.sizes[1] ? clean.sizes[1] + ", deleted for good" : "Empty"
    ConfirmButton {
      label: "Empty"
      enabled: !!clean.sizes[1]
      onConfirmed: cleaner.exec(["gio", "trash", "--empty"])
    }
  }
  Setting {
    label: "AUR build cache"
    hint: clean.sizes[2] ? clean.sizes[2] + " of sources yay keeps after building" : "Empty"
    Button { text: "Clean"; enabled: !!clean.sizes[2]; onClicked: cleaner.exec(["sh", "-c", 'rm -rf "$HOME/.cache/yay"/*']) }
  }

  // every line of the report: the shell's own checks, then the system's
  Process {
    id: health
    property var lines: []
    command: ["sh", "-c", `"$HOME/.local/bin/ringo-shell" call doctor check
      echo; echo "[system]"
      f=$(systemctl --failed --no-legend --plain | awk '{print $1}' | tr '\\n' ' '); echo "  failed services: \${f:-none}"
      f=$(systemctl --user --failed --no-legend --plain | awk '{print $1}' | tr '\\n' ' '); echo "  failed user services: \${f:-none}"
      df -hP / "$HOME" | awk 'NR>1 && !seen[$6]++ {print "  disk " $6 ": " $5 " used, " $4 " free"}'
      echo "  clock synchronized: $(timedatectl show -p NTPSynchronized --value)"`]
    stdout: StdioCollector { onStreamFinished: health.lines = text.trim().split("\n") }
  }
  RowLayout {
    Layout.topMargin: 6
    Section { text: "Health"; Layout.fillWidth: true }
    Button { text: health.running ? "Checking…" : "Check again"; enabled: !health.running; onClicked: health.running = true }
  }
  Repeater {
    model: health.lines
    T {
      required property string modelData
      Layout.fillWidth: true
      text: modelData
      color: /^\s*error|missing required: (?!none)|failed.*: (?!none)|^verdict: (?!ok)/.test(modelData) ? Theme.deleting : Theme.fg4
      size: -1
      wrapMode: Text.Wrap
      elide: Text.ElideNone
    }
  }
  Item { Layout.fillHeight: true }
}
