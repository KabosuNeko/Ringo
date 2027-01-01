# Repository Guidelines

## Project Overview

Personal Arch + Niri (Wayland) desktop configuration. One Quickshell process draws the bar, panels, launcher, wallpaper and lock screen. It is QML and plain JavaScript only, run by dux-qt-runtime, a Quickshell fork with the same QML API (`import Quickshell`). That package is only a library; `install.sh` builds `~/.local/bin/qs` from two lines of C around it. The night light is the `wlsunset` process the shell spawns and watches.

## Architecture & Data Flow

One process, all in `home/.config/ringo-shell/`, an implicit Quickshell module:

1. **UI** (`*.qml`) - `shell.qml` is the root: it hosts every overlay and declares the IPC surface.
2. **Controllers** (`*Controller.qml`, `StateStore.qml`, `Notifier.qml`, `CliphistModel.qml`, `SystemMonitor.qml`) - `pragma Singleton`, created on first use. They wrap a Quickshell service or a `Process` and expose the result as properties.
3. **Pure JS** (`*.js`, `.pragma library`) - parsing and ranking without QML types, so it can be tested headless.

Data flow:

- Quickshell services (Networking, Bluetooth, Pam, UPower, PipeWire) or `Process` output -> controller property -> UI.
- UI action -> function on a controller, or `Quickshell.execDetached([...])` for a program nobody waits for.
- Shell -> `IpcHandler` targets -> `ringo-shell call <target> <fn>` from keybinds and scripts.

State split (do not mix these):

- **User configuration**: `~/.config/ringo-shell/config.jsonc`, read through `Config.qml` (`FileView` + `jsonc.js`, watched, applies on save). It is the user's own file, copied from `config.example.jsonc` by `install.sh`; the repo ignores it.
- **Runtime state**: `StateStore.qml` for what the UI mutates (night light on/off + force, wallpaper mode, slideshow, Quiet Mode, Bluetooth on/off, the locked session), in `~/.local/state/quickshell/ringo-shell/state.json`. Keys have dots, so it is `FileView` + `JSON.parse`, not `JsonAdapter`.

- **Colours**: `WallpaperController` scans with `ringo-colors scan`, `palette.js` lifts the accents, `ringo-colors apply` is the only
  writer: it renders the pywal16 templates in `~/.cache/wal` (which read the accent as `{accent}`) and tells open apps. Fixed themes
  are not lifted. GTK rereads a theme only when its name changes, so gsettings goes back and forth between `Ringo` and `Ringo-b`.

- **niri**: `NiriSettings.qml` turns the keys Settings changed into `niri.kdl` in the state directory through `niri.js`; niri's own files are never written. `focus-follows-mouse` lives only there, because a later file cannot turn it off.

## Key Directories

| Path | Purpose |
| :--- | :--- |
| `home/.config/ringo-shell/` | The shell: `shell.qml`, panels, controllers, `Config.qml`, `Theme.qml` |
| `home/.config/niri/autostart.kdl` | What starts with the session; the night light is started by `NightLightController`, not from here |
| `home/.config/niri/` | Compositor config: `config.kdl` includes `keybinds/rules/settings/autostart.kdl` |
| `home/.local/bin/` | User scripts: `ringo-shell`, `record.sh`, `color-picker.sh`, `scratchpad.sh`, `tmux-session.sh` (shows a session), `clip-store.sh` (what `wl-paste --watch` runs), `grab.sh` (OCR, QR, downloads, croc), `ringo-colors` (the palette, to every app) |
| `home/.config/ringo-shell/settings/` | The Settings window: `SettingsWindow.qml`, one `Set<Name>.qml` per page, and its controls |
| `firefox/` | userChrome.css, userContent.css, user.js; `install.sh` links them into every profile. Same as Loom's, so keep the `--loom-*` names |
| `home/.local/share/themes/Ringo/` | The GTK 3 and GTK 4 theme; libadwaita only reads `gtk-4.0/gtk.css` in `~/.config` |
| `scripts/` | `gen-keybinds-doc.sh` (docs generator + `--check`) and the `test-*` checks |
| `docs/KEYBINDS.md` | **Generated** reference — never edit by hand |
| `home/` | GNU Stow package; every file is symlinked into `$HOME` |

## Development Commands

```sh
# restart the shell and look at it
pkill -x qs; setsid nohup ~/.local/bin/ringo-shell >/dev/null 2>&1 &   # it stays and restarts a crashed qs; pkill ends it

# health report, IPC, logs
ringo-shell call doctor check
ringo-shell call nightLight status
tail -f /run/user/1000/quickshell/by-id/*/log.log     # ERROR / TypeError lines

# compositor config check, keybind docs, script lint, installer dry run
niri validate
scripts/gen-keybinds-doc.sh && scripts/gen-keybinds-doc.sh --check
sh -n install.sh
grep -lE '^#!.*\b(sh|bash|dash|ksh)\b' install.sh home/.local/bin/* scripts/*.sh | xargs shellcheck --severity=warning
./install.sh --dry-run --non-interactive --profile core
```

QML files need no build step, but **a newly added QML file must be stowed** (`stow --restow --no-folding -t "$HOME" home`) or Quickshell cannot see it — the module listing comes from the config directory.

## Code Conventions & Common Patterns

**Controllers**

- Surface failures, do not swallow them: an `error`/`errorMessage` property the UI shows. `Notifier.post()` sends user-visible notifications.
- Quickshell only logs what NetworkManager, BlueZ and friends refuse; derive the error from the state that did not change (see `WifiController`, `BluetoothController`).
- No polling loops. Timers only run while their UI is on screen (telemetry) or on a long interval (weather, 1 h).
- A program that is not installed never fires `Process.onExited`, only `runningChanged`. `setpriv` in front turns it into exit code 127.
- Long-running children (`wlsunset`, the sleep inhibitor) start through `setpriv --pdeathsig TERM`, or a crash of the shell leaves them behind.
- Pass values to `sh -c` as arguments (`"$1"`), never inside the script text.
- `/proc` and `/sys` files: `FileView { blockAllReads: true }`, `reload()`, then `text()`.

**QML**

- 2-space indent, PascalCase components, one component per file.
- Colours, fonts and sizes come from `Theme.*` and `Config.*` (`Theme.font*`, `Theme.radius*`, `Theme.motion*`); no new hardcoded values (the recording dot is the one deliberate exception).
- Animations: `Behavior on <prop> { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }`. Never leave an infinite animation running in an invisible item — it repaints the scene forever.
- Overlays (launcher, clipboard, power menu, keybinds, …) are hosted in an `OverlaySlot` inside `shell.qml`, gated by `blocked:` on higher-priority surfaces, and closed from `closeOverlays()`.
- A panel takes `shown` + `onCloseRequested`, so the host stays in charge of state.
- Paths from `config.jsonc` may start with `~/` — expand them (`WallpaperController.expand()`).

**IPC and keybinds**

- Add a target in `shell.qml`: `IpcHandler { target: "foo"; function bar(): void { ... } }`, then bind it in `home/.config/niri/keybinds.kdl`: `Mod+X hotkey-overlay-title="…" { spawn-sh "ringo-shell call foo bar"; }`.
- After editing `keybinds.kdl` or adding/removing IPC functions, regenerate `docs/KEYBINDS.md` (CI runs `--check`).

## Important Files

| File | Why it matters |
| :--- | :--- |
| `home/.config/ringo-shell/shell.qml` | Root of the shell: controller wiring, every overlay, all IPC targets, `doctorReport()` |
| `home/.config/ringo-shell/Config.qml` + `config.example.jsonc` | User knobs (bar, notifications, weather, terminal, wallpaper, night light, slideshow) |
| `home/.config/ringo-shell/Theme.qml` | The shell's colours, from `~/.cache/wal/colors.json`; keeps text readable |
| `home/.config/niri/autostart.kdl` | What starts with the session (`ringo-shell`, `fcitx5`, clipboard watchers) |
| `home/.local/bin/ringo-shell` | Launcher + IPC client (`ringo-shell call …`) |
| `home/.config/ringo-shell/WallpaperController.qml` | `ringo-colors` -> palette -> image, scaling mode, slideshow; drawn by `Wallpaper.qml` and `BlurredWallpaper.qml` |
| `home/.config/ringo-shell/LockController.qml` | PAM, the locked session on disk, lock before sleep |
| `home/.config/ringo-shell/NightLightController.qml` | `wlsunset` lifecycle, override signals, location |
| `install.sh` | Arch installer: `--dry-run`, `--yes`, `--non-interactive`, `--profile core\|full` |
| `docs/KEYBINDS.md` | Generated from `keybinds.kdl` + `shell.qml` |

## Runtime/Tooling Preferences

- **Arch Linux only**, **Niri** compositor, **dux-qt-runtime** (0.4.x); no X11 fallback, no other distro path.
- The runtime tools are listed in `pkg.txt`; `ringo-shell call doctor check` reports which are missing and whether they are required.
- Deployment is GNU Stow (`home/` -> `$HOME`).
- Scripts: POSIX `sh` when they must run anywhere (`record.sh`), bash otherwise, Python 3 for `scratchpad.sh` (despite the `.sh` name). They prefer `ringo-shell call notify post …` and fall back to `notify-send`.
- No build step: `wal` (pywal16) is the only interpreter in the runtime path.

## Testing & QA

Headless checks, no compositor needed:

```sh
sh scripts/test-shell-js.sh        # the .js helpers inside qs (QT_QPA_PLATFORM=offscreen)
sh scripts/test-config-jsonc.sh    # JSONC load and serialized writes, inside qs
sh scripts/test-radios.sh          # Network page and airplane mode with stub radios, inside qs
node scripts/test-fuzzy.js         # launcher ranking
node scripts/test-niri-settings.js # Settings to niri config
node scripts/test-shell-logic.js   # JSONC edits, notification queue, quiet hours
sh scripts/test-session-scripts.sh # ringo-shell restarts, clip-store.sh, with stubs
sh scripts/test-colors.sh          # ringo-colors with stubs
sh scripts/test-tmux-session.sh    # tmux-session.sh with stubs
sh scripts/test-install.sh         # the installer in a throwaway $HOME, with stubbed system tools
```

1. **CI** (`.github/workflows/build.yml`): the checks above (the `qs` ones in an Arch container), `sh -n install.sh`, `shellcheck --severity=warning`, a `qmlformat` parse of every QML file, and `scripts/gen-keybinds-doc.sh --check`.
2. **Runtime self-check**: `ringo-shell call doctor check` prints the wallpaper, the night light, the palette/state files and every external tool, with a `verdict:` line. Tools and files are looked up at startup and after each report, so run it twice after installing something.
3. **Manual smoke**: restart the shell, check the log for `ERROR` and `TypeError`, look at the surface (`niri msg action screenshot-screen`), exercise the IPC command you touched. Never claim a UI change works without having seen the surface or the reported state.

QML lint: after editing QML, run this from the repo root:

```sh
~/.agents/skills/quickshell/scripts/quickshell-qmllint --root "$PWD/home/.config/ringo-shell"
```

The script belongs to omochi's `quickshell` skill; on a machine without it, skip the step and say it was not run. It always exits non-zero for now, because of old warnings (about 392, mostly `[unqualified]`). Ignore the exit code: compare the output before and after the edit, and fix only new warnings in the files you touched. `PanelWindow is not creatable` and `Type margins ... not resolved` are false positives. It is not in CI, which does not have the skill.

PAM: never test wrong passwords against `system-auth` (`pam_faillock` locks the account); point `PamContext.configDirectory` at a scratch directory with `pam_permit`/`pam_deny` configs. `pam/fingerprint` is the lock screen's second, optional conversation.

Still uncovered: layer-shell placement and the lock surface (they need niri), and the IPC surface against `docs/KEYBINDS.md`.
