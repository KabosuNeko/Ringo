import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs

ColumnLayout {
  id: page
  readonly property var s: Config.s
  property var themes: ({ icons: [], cursors: [] })
  property var colourThemes: []

  Process {
    running: true
    command: ["wal", "--theme"]
    // "name (last used)", "random (select a random dark theme)"
    stdout: StdioCollector { onStreamFinished: page.colourThemes = [...new Set(text.split("\n").filter(l => l.startsWith(" - ")).map(l => l.slice(3).replace(/ \(.*\)$/, "").trim()))].sort() }
  }
  spacing: 10

  // a folder with only cursors is no icon theme
  Process {
    running: true
    command: ["sh", "-c", `for d in /usr/share/icons "$HOME/.icons" "$HOME/.local/share/icons"; do for t in "$d"/*/; do t=\${t%/}
      [ -d "$t/cursors" ] && printf 'cursors\\t%s\\n' "\${t##*/}"
      [ -f "$t/index.theme" ] && [ "$(ls "$t" | grep -vxE 'cursors|index.theme|cursor.theme' | head -n1)" ] && printf 'icons\\t%s\\n' "\${t##*/}"
      done; done; exit 0`]
    stdout: StdioCollector {
      onStreamFinished: {
        const found = { icons: [], cursors: [] }
        for (const [kind, name] of text.split("\n").map(l => l.split("\t")))
          // the second name of ringo-colors' theme
          if (name && name !== "default" && name !== "Reversal-Ringo-b" && !found[kind].includes(name)) found[kind].push(name)
        page.themes = { icons: found.icons.sort(), cursors: found.cursors.sort() }
      }
    }
  }
  // GTK and Qt read their files when an app starts
  function setGtk(key: string, value: string): void {
    gtk.exec(["sh", "-c", `for v in 3 4; do f=$HOME/.config/gtk-$v.0/settings.ini
        mkdir -p "\${f%/*}"; [ -f "$f" ] || printf '[Settings]\\n' > "$f"
        if grep -q "^$1=" "$f"; then sed -i --follow-symlinks "s|^$1=.*|$1=$2|" "$f"; else printf '%s=%s\\n' "$1" "$2" >> "$f"; fi || exit
      done
      [ "$1" != gtk-icon-theme-name ] || [ ! -f "$HOME/.config/qt6ct/qt6ct.conf" ] || sed -i --follow-symlinks "s|^icon_theme=.*|icon_theme=$2|" "$HOME/.config/qt6ct/qt6ct.conf"
      case $1 in
        gtk-icon-theme-name) gsettings set org.gnome.desktop.interface icon-theme "$2" ;;
        gtk-cursor-theme-name) gsettings set org.gnome.desktop.interface cursor-theme "$2" ;;
        gtk-cursor-theme-size) gsettings set org.gnome.desktop.interface cursor-size "$2" ;;
      esac`, "sh", key, value])
  }
  Process {
    id: gtk
    property string error: ""
    stderr: StdioCollector { id: gtkError }
    onExited: code => error = code === 0 ? "" : gtkError.text.trim()
  }

  Section { text: "Wallpaper" }
  Setting {
    label: "Picture"
    hint: WallpaperController.error || WallpaperController.path.split("/").pop()
    Button { text: "Choose…"; onClicked: Quickshell.execDetached([Quickshell.env("HOME") + "/.local/bin/ringo-shell", "call", "wallpaperSwitcher", "open"]) }
  }
  Setting {
    label: "Folder"
    Field { text: Config.s.wallpapersDir; placeholder: "~/Pictures/Wallpapers"; onAccepted: t => Config.set("wallpapersDir", t.trim() || "~/Pictures/Wallpapers") }
  }
  Setting {
    label: "Fit"
    Select { options: WallpaperController.modes; current: WallpaperController.mode; onPicked: v => WallpaperController.setMode(v) }
  }
  Setting {
    label: "Change on a timer"
    hint: "A random one from the folder"
    Toggle { checked: WallpaperController.slideshowEnabled; onToggled: on => WallpaperController.slideshowEnabled = on }
  }
  Setting {
    visible: WallpaperController.slideshowEnabled
    label: "Change every"
    Range { value: Config.s.slideshowIntervalMinutes; from: 5; to: 240; step: 5; suffix: " min"; onMoved: v => Config.set("slideshowIntervalMinutes", v) }
  }
  Setting {
    label: "Colours"
    hint: "Of the shell and every app that follows it"
    Select {
      options: [{ value: "", label: "From the wallpaper" }].concat(page.colourThemes.map(t => ({ value: t, label: t })))
      current: page.s.theme
      onPicked: v => Config.set("theme", v)
    }
  }
  Setting {
    label: "Accent"
    hint: "Auto takes it from the colours"
    ColorPick { value: page.s.accentColor; choices: [{ value: "", label: "Auto" }]; onPicked: v => Config.set("accentColor", v) }
  }

  Section { text: "Shell" }
  Setting {
    label: "Font"
    Select { options: Qt.fontFamilies(); current: Theme.fontFamily; onPicked: v => Config.set("textFontFamily", v) }
  }
  Setting {
    label: "Scale"
    hint: "The island and its panels"
    Range { value: Config.s.dpiScale; from: 0.8; to: 2; step: 0.1; decimals: 1; suffix: "x"; onMoved: v => Config.set("dpiScale", v) }
  }

  Setting {
    label: "Text size"
    Range { value: page.s.textSize; from: 11; to: 14; suffix: " px"; onMoved: v => Config.set("textSize", v) }
  }
  Setting {
    label: "Opacity"
    hint: "Of the bar and the panels"
    Range { value: page.s.surfaceOpacity * 100; from: 70; to: 100; step: 5; suffix: "%"; onMoved: v => Config.set("surfaceOpacity", v / 100) }
  }
  Setting {
    label: "Reduce motion"
    hint: "No animations in the shell or in niri"
    Toggle { checked: page.s.reduceMotion; onToggled: on => Config.set("reduceMotion", on) }
  }

  Section { text: "Applications" }
  T { Layout.fillWidth: true; text: gtk.error || "For apps started after the change"; color: gtk.error ? Theme.deleting : Theme.fg4; size: -2 }
  Setting {
    label: "Icon theme"
    Select { options: page.themes.icons; current: page.s.iconTheme; onPicked: v => { Config.set("iconTheme", v); page.setGtk("gtk-icon-theme-name", v) } }
  }
  Setting {
    label: "Cursor theme"
    Select { options: page.themes.cursors; current: page.s.cursorTheme; onPicked: v => { Config.set("cursorTheme", v); page.setGtk("gtk-cursor-theme-name", v) } }
  }
  Setting {
    label: "Cursor size"
    Select {
      options: [16, 24, 32, 48, 64].map(n => ({ value: n, label: n + " px" }))
      current: page.s.cursorSize
      onPicked: v => { Config.set("cursorSize", v); page.setGtk("gtk-cursor-theme-size", String(v)) }
    }
  }
  Item { Layout.fillHeight: true }
}
