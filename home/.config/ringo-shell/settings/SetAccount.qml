import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs

// The user's picture (~/.pfp.png, shown on the dashboard), full name and password.
// The full name goes through pkexec: Arch's login.defs (CHFN_RESTRICT rwh) keeps users from changing their own.
ColumnLayout {
  id: page
  readonly property string pfp: WallpaperController.expand(Config.displayPicture)
  property string fullName: ""
  // bumped after a new picture: the same path would come from Qt's image cache
  property int pictureVersion: 0
  spacing: 10

  Process {
    id: who
    running: true
    command: ["sh", "-c", 'getent passwd "$(id -un)" | cut -d: -f5 | cut -d, -f1']
    stdout: StdioCollector { onStreamFinished: page.fullName = text.trim() }
  }
  // a square 256 px copy in ~/.pfp.png, never over the file displayPicture or a link leads to: that may be the only copy
  readonly property string ownPicture: Quickshell.env("HOME") + "/.pfp.png"
  Process {
    id: pick
    command: ["sh", "-c", `f=$(zenity --file-selection --title="Choose a picture" --file-filter="Images | *.png *.jpg *.jpeg *.webp *.gif") || exit 1
      magick "$f[0]" -resize 256x256^ -gravity center -extent 256x256 "png:$1.new" && mv -f "$1.new" "$1"`, "sh", page.ownPicture]
    onExited: code => {
      if (code !== 0) return
      if (page.pfp !== page.ownPicture) Config.set("displayPicture", "~/.pfp.png")
      page.pictureVersion++
    }
  }
  Process { id: remove; command: ["gio", "trash", page.pfp]; onExited: page.pictureVersion++ }
  Process { id: rename; onExited: who.running = true }

  RowLayout {
    spacing: 14
    Rectangle {
      width: 72; height: 72
      clip: true
      color: Theme.accent
      T { anchors.centerIn: parent; text: "󰀄"; color: Theme.walBg; size: 14 }
      Image {
        anchors.fill: parent
        source: "file://" + page.pfp + "?" + page.pictureVersion
        cache: false
        sourceSize: Qt.size(144, 144)
        fillMode: Image.PreserveAspectCrop
      }
    }
    ColumnLayout {
      spacing: 2
      T { text: page.fullName || SystemMonitor.username; font.bold: true; size: 2 }
      T { text: SystemMonitor.username + "@" + SystemMonitor.hostname; color: Theme.fg4 }
    }
  }

  Setting {
    label: "Picture"
    hint: "Cropped to a square; also the dashboard's"
    RowLayout {
      spacing: 8
      Button { text: "Choose…"; onClicked: pick.running = true }
      Button { text: "Remove"; onClicked: remove.running = true }
    }
  }
  Setting {
    label: "Full name"
    hint: "Applied on Enter; asks for the admin password"
    Field {
      text: page.fullName
      placeholder: "Your name"
      // chfn refuses these itself, but a silent refusal is a poor way to learn it
      onAccepted: t => {
        if (t.trim() === page.fullName || /[:,=\n]/.test(t)) return
        rename.command = ["pkexec", "chfn", "-f", t.trim(), SystemMonitor.username]
        rename.running = true
      }
    }
  }
  Setting {
    label: "Password"
    hint: "passwd asks for the old one and the new one in a terminal"
    Button { text: "Change…"; onClicked: Quickshell.execDetached([Config.defaultTerminal, "-e", "sh", "-c", 'passwd; printf "\\nPress Enter to close. "; read -r _']) }
  }
  Item { Layout.fillHeight: true }
}
