import QtQuick
import QtQuick.Layouts
import Quickshell
import qs

// Checking never installs; updating opens a terminal, detached: a shell reload must not kill a running pacman.
ColumnLayout {
  id: page
  readonly property var sections: UpdatesController.sections
  readonly property date checked: UpdatesController.checked
  readonly property int behind: UpdatesController.behind
  spacing: 10

  function terminal(script: string): void {
    Quickshell.execDetached([Config.defaultTerminal, "-e", "sh", "-c", script + '; printf "\\nDone (%s). Enter closes.\\n" "$?"; read -r _'])
  }
  Component.onCompleted: UpdatesController.refresh()

  RowLayout {
    Layout.fillWidth: true
    spacing: 8
    T {
      Layout.fillWidth: true
      readonly property int packages: page.sections.repo.length + page.sections.aur.length
      text: UpdatesController.checking ? "Checking…" : packages + page.behind === 0 ? "Everything is up to date"
        : page.sections.repo.length + " packages, " + page.sections.aur.length + " from the AUR" + (page.behind > 0 ? ", Ringo " + page.behind + " commits behind" : "")
      font.bold: true
    }
    Button { text: "Check now"; enabled: !UpdatesController.checking; onClicked: UpdatesController.refresh() }
  }
  T { visible: page.checked.getTime() > 0; text: "Last checked " + Qt.formatDateTime(page.checked, "ddd hh:mm"); color: Theme.fg4; size: -2 }

  Setting {
    label: "System packages"
    hint: "yay -Syu in a terminal: it shows the changes and asks first"
    Button { text: "Update"; accent: page.sections.repo.length + page.sections.aur.length > 0; onClicked: page.terminal("yay -Syu") }
  }
  Setting {
    label: "Ringo"
    hint: "Pulls from git and links new files; log in again to run the new shell"
    Button {
      text: "Update"
      accent: page.behind > 0
      onClicked: page.terminal(UpdatesController.repo + ' && git pull --ff-only && stow --restow --no-folding -t "$HOME" home')
    }
  }

  Setting {
    label: "Count on the bar"
    hint: "Checks every 3 hours; off: only when this page opens"
    Toggle { checked: Config.s.barUpdates; onToggled: on => Config.set("barUpdates", on) }
  }

  Section { text: "Pending"; visible: page.sections.repo.length + page.sections.aur.length > 0 }
  Repeater {
    model: page.sections.repo.concat(page.sections.aur.map(l => l + "  (AUR)"))
    T { required property var modelData; Layout.fillWidth: true; text: modelData; color: Theme.fg4 }
  }
  Item { Layout.fillHeight: true }
}
