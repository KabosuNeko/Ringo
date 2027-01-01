import QtQuick
import QtQuick.Layouts
import Quickshell
import qs

ColumnLayout {
  spacing: 10
  function call(target: string): void { Quickshell.execDetached([Quickshell.env("HOME") + "/.local/bin/ringo-shell", "call", target, "open"]) }
  Component.onCompleted: CliphistModel.refresh()

  Section { text: "Launcher" }
  Setting {
    label: "Opens on"
    hint: "What Super+D starts in; Tab goes to the others"
    Select {
      options: [{ value: "apps", label: "Apps" }, { value: "files", label: "Files" }, { value: "windows", label: "Windows" }, { value: "projects", label: "Projects" }, { value: "tmux", label: "Tmux sessions" }]
      current: Config.s.launcherMode
      onPicked: v => Config.set("launcherMode", v)
    }
  }
  Setting {
    label: "Web search"
    hint: "What ?words search; a page of your own: its address with %s for the words"
    ColumnLayout {
      readonly property bool stretches: true
      spacing: 6
      Select {
        Layout.fillWidth: true
        readonly property var engines: [{ value: "", label: "Firefox's engine" },
          { value: "https://duckduckgo.com/?q=%s", label: "DuckDuckGo" }, { value: "https://www.google.com/search?q=%s", label: "Google" },
          { value: "https://search.brave.com/search?q=%s", label: "Brave" }, { value: "https://www.startpage.com/do/search?q=%s", label: "Startpage" }]
        options: engines.some(e => e.value === Config.s.searchUrl) ? engines : engines.concat([{ value: Config.s.searchUrl, label: "Your own" }])
        current: Config.s.searchUrl
        onPicked: v => Config.set("searchUrl", v)
      }
      Field {
        Layout.fillWidth: true
        placeholder: "https://example.org/search?q=%s"
        onAccepted: t => { if (/^https?:\/\/\S+$/.test(t.trim()) && t.includes("%s")) Config.set("searchUrl", t.trim()) }
      }
    }
  }

  Section { text: "Clipboard" }
  Setting {
    label: "History"
    hint: CliphistModel.totalCount + " entries, kept by cliphist; passwords too, unless the app marks them as such"
    RowLayout {
      spacing: 8
      Button { text: "Open"; onClicked: call("cliphist") }
      ConfirmButton { label: "Clear"; enabled: CliphistModel.totalCount > 0; onConfirmed: CliphistModel.clearAll() }
    }
  }

  Setting {
    label: "Pause the history"
    hint: "What is copied meanwhile is not kept; ends with the session"
    Toggle { checked: CliphistModel.paused; onToggled: on => CliphistModel.setPaused(on) }
  }

  Section { text: "Wallpaper switcher" }
  Setting {
    label: "Close after picking"
    Toggle { checked: Config.s.wsCloseOnWallpaperSet; onToggled: on => Config.set("wsCloseOnWallpaperSet", on) }
  }
  Setting {
    label: "Animation"
    Toggle { checked: Config.s.wsAnimation; onToggled: on => Config.set("wsAnimation", on) }
  }

  Section { text: "Keybinds" }
  Setting {
    label: "Every key"
    hint: "Super+/; they are set in ~/.config/niri/keybinds.kdl"
    Button { text: "Show"; onClicked: call("keybinds") }
  }
  Item { Layout.fillHeight: true }
}
