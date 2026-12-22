pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Pending updates: repo packages (checkupdates, no root), the AUR (yay -Qua) and Ringo's own commits.
Singleton {
  id: root

  property var sections: ({ repo: [], aur: [], ringo: [] })
  property date checked
  readonly property bool checking: check.running
  readonly property int behind: Number(sections.ringo[0] ?? 0) || 0
  readonly property int count: sections.repo.length + sections.aur.length + (behind > 0 ? 1 : 0)
  // the shell's files are links into the repo
  readonly property string repo: 'cd "$(dirname "$(readlink -f "$HOME/.config/ringo-shell/shell.qml")")/../../.."'

  function refresh(): void { check.running = true }

  Timer {
    running: Config.s.barUpdates
    repeat: true
    // the first one waits out the login
    interval: root.checked.getTime() > 0 ? 3 * 3600 * 1000 : 30000
    onTriggered: root.refresh()
  }

  Process {
    id: check
    // a missing tool or no network leaves its section empty
    command: ["sh", "-c", `echo @@repo; checkupdates 2>/dev/null; echo @@aur; yay -Qua 2>/dev/null; echo @@ringo; ${root.repo} &&
      GIT_SSH_COMMAND="ssh -o BatchMode=yes -o ConnectTimeout=10" GIT_TERMINAL_PROMPT=0 timeout 30 git fetch -q 2>/dev/null && git rev-list --count "HEAD..@{u}" 2>/dev/null; true`]
    stdout: StdioCollector {
      onStreamFinished: {
        const found = { repo: [], aur: [], ringo: [] }
        let current = null
        for (const line of text.split("\n")) {
          if (line.startsWith("@@")) current = found[line.slice(2)]
          else if (current && line.trim() !== "") current.push(line.trim())
        }
        root.sections = found
        root.checked = new Date()
      }
    }
  }
}
