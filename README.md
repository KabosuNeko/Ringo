<div align="center">
  <img src="https://github.com/user-attachments/assets/ac1d9feb-5fda-4bac-ae40-bacb5d0beb46" alt="Ringo Logo" width="160" />
  <h1>Ringo</h1>
  <p><b>A clean, distraction-free Niri desktop driven by a Quickshell island.</b></p>
  <p>
    <a href="https://github.com/YaLTeR/niri"><img src="https://img.shields.io/badge/Compositor-Niri-5e81ac?style=flat-square" alt="Niri" /></a>
    <a href="https://github.com/duxlabs-dev/dux-qt-runtime"><img src="https://img.shields.io/badge/Shell-dux--qt--runtime-b48ead?style=flat-square" alt="dux-qt-runtime" /></a>
    <a href="https://archlinux.org"><img src="https://img.shields.io/badge/OS-Arch_Linux-1793d1?style=flat-square" alt="Arch Linux" /></a>
    <a href="https://github.com/KabosuNeko/Ringo/blob/main/LICENSE"><img src="https://img.shields.io/badge/License-MIT-a3be8c?style=flat-square" alt="License" /></a>
  </p>
</div>

---

## Preview

| <img width="1920" height="1080" alt="screenshot_1" src="https://github.com/user-attachments/assets/411d7fcc-ba95-4d1c-bc0a-e42f19b012fa" /> | <img width="1920" height="1080" alt="screenshot_2" src="https://github.com/user-attachments/assets/58102f54-8fd8-4645-b7ca-5b0641c3dca7" /> |
|---|---|
| <img width="1920" height="1080" alt="screenshot_3" src="https://github.com/user-attachments/assets/bf5fb964-78ee-4985-b227-f2e4bb78b2af" /> | <img width="1920" height="1080" alt="screenshot_4" src="https://github.com/user-attachments/assets/48dc4ba1-277a-4523-a57c-6d3d8731fe35" /> |

---

One Quickshell process is the whole shell: bar, launcher, notification daemon, clipboard history, control center, mini dashboard, OSDs, lock screen, polkit agent and wallpaper. It is plain QML and JavaScript; the night light is [`wlsunset`](https://git.sr.ht/~kennylevinsen/wlsunset), started and watched by the shell.

## Core Components

- **Compositor** — [Niri](https://github.com/YaLTeR/niri), scrollable tiling.
- **Shell** — `ringo-shell`, QML on [dux-qt-runtime](https://github.com/duxlabs-dev/dux-qt-runtime), a [Quickshell](https://quickshell.org) fork that takes the same QML and uses much less memory. The package is only a library, so the installer compiles a two-line `~/.local/bin/qs` to run it.
- **Wallpaper** — `fill`, `fit`, `stretch`, `tile` or `spread`; drawn by the shell on the background layer.
- **Night light** — sun-following colour temperature, applied by `wlsunset` through `wlr-gamma-control`.
- **Terminal** — [foot](https://codeberg.org/dnkl/foot). **Login** — [ly](https://github.com/fairyglade/ly).
- **Palette** — [pywal16](https://github.com/eylles/pywal16) generates `colors.json`, foot colours and the GTK 3, GTK 4/libadwaita and qt6ct colours from the wallpaper (`home/.config/wal/templates/`).
- **Audio** — WirePlumber makes a newly connected headset or output the default sink instead of keeping the last remembered one (`home/.config/wireplumber/`).
- **Themes** — Gruvbox GTK/icon themes, Adwaita cursors (see `pkg.txt`).
- Everything else the shell drives (`cliphist`, `wl-clipboard`, `wl-screenrec`, `power-profiles-daemon`, …) is in `pkg.txt`; `ringo-shell call doctor check` reports what is missing.

## Installation

```sh
git clone https://github.com/KabosuNeko/Ringo.git ~/Ringo
cd ~/Ringo
./install.sh
```

The installer asks before each step. Flags:

```sh
./install.sh --dry-run --non-interactive --profile core   # print the plan, change nothing
./install.sh --profile core|full                          # core skips the optional extras
./install.sh --yes                                        # answer yes to every prompt
```

It installs `yay` and the `pkg.txt` packages, deploys the dotfiles with GNU Stow and builds `~/.local/bin/qs`.

Stow refuses to replace files it does not own, so the deploy is simulated with `stow -n` first: if you already have a hand-written `~/.config/niri/config.kdl`, the installer stops, names every conflicting file and changes nothing. Move them aside (or copy in only what you want) and run it again.

## Maintenance

```sh
cd ~/Ringo && git pull && stow --restow --no-folding -t ~ home   # update + re-link
cd ~/Ringo && stow -n -t ~ home                                  # preview
cd ~/Ringo && stow -D -t ~ home                                  # unlink (your files stay)
```

Coming from a version whose `config.jsonc` was a link into the repo: turn it into your own file before the `git pull`, or the pull takes your settings away.

```sh
cd ~/Ringo && cp --remove-destination home/.config/ringo-shell/config.jsonc ~/.config/ringo-shell/config.jsonc
git checkout home/.config/ringo-shell/config.jsonc
```

Coming from a version that ran on Quickshell: install the new packages and build `qs` once, then restart the shell.

```sh
sudo pacman -S --needed dux-qt-runtime brightnessctl gcc
printf '%s\n' '#include <dux-qt-runtime/dux_qt_runtime.h>' 'int main(int argc, char **argv) { return dqr_main(argc, argv); }' |
  cc -O2 -x c - -o ~/.local/bin/qs -ldux-qt-runtime
```

## Configuration

`~/.config/ringo-shell/config.jsonc` is the shell's configuration, your own copy of `config.example.jsonc`. It is watched, so saving applies immediately; so is everything under `~/.config/niri/`. JSONC line/block comments and trailing commas are supported, and Settings preserves them when writing.

| Key | Default | What it does |
| :--- | :--- | :--- |
| `displayPicture` | `~/.pfp.png` | Avatar on the dashboard. Settings > Account points it at a copy in the state directory and never writes to `~/.pfp.png` |
| `clockFormat` | `hh:mm` | Clock format on the bar |
| `pillTopMargin` / `pillBottomMargin` | `9` / `26` | Vertical margins of the island |
| `textFontFamily` / `nerdFontFamily` | `Maple Mono NF` | Text and icon fonts |
| `pillScale` / `dpiScale` | `1.0` / `1.4` | Island scale and global DPI multiplier |
| `notificationDisplayTime` | `3000` | Toast duration, ms |
| `maxNotificationsInStack` | `20` | Notification history depth |
| `avoidDuplicateNotifications` | `true` | Collapse repeats into `(n)` |
| `quietHours`, `quietStart` / `quietEnd` | `false`, `22:00` / `07:00` | Quiet mode by itself between two times |
| `quietRecording` | `false` | No popups while the screen is recorded |
| `osdDuration` | `800` | On-screen display duration, ms |
| `weatherLocation` | `Ho Chi Minh City` | City for the weather widget — and the night light's coordinates |
| `weatherUnits` | `metric` | `metric` or `imperial` |
| `weatherRefreshInterval` | `3600000` | Weather refresh, ms |
| `defaultTerminal` | `foot` | Terminal the launcher runs commands in |
| `wallpapersDir` | `~/Pictures/Wallpapers` | Folder the switcher and the slideshow read |
| `wsCloseOnWallpaperSet` / `wsAnimation` | `true` | Wallpaper switcher behaviour |
| `nightLightLowTemperature` / `nightLightHighTemperature` | `4000` / `6500` | Night and day temperature, K (`6500` is neutral) |
| `nightLightGamma` | `1.0` | wlsunset gamma / colour intensity (`1.0` is neutral) |
| `nightLightLatitude` / `nightLightLongitude` | `0` / `0` | Pin the location; `0` follows `weatherLocation` |
| `slideshowIntervalMinutes` | `30` | How often the slideshow rotates the wallpaper |
| `idleDimSeconds` / `idleLockSeconds` | `300` / `330` | When the screen dims and the lock screen appears |
| `idleScreenOffSeconds` / `idleSuspendSeconds` | `360` / `600` | When monitors power off; `0` disables auto-suspend |
| `lockFingerprint` | `false` | Unlock with a finger next to the password; needs `fprintd` and `fprintd-enroll` |

The Settings window (`Super+Ctrl+S`) edits all of this and more: network, sound, screens, input, power, looks, the bar, windows, notifications, default apps, capture, updates and the system. A key it changes is added to this file; the full list with defaults is at the top of `Config.qml`. Runtime toggles (night light on/off and force, wallpaper mode, slideshow on/off, muted apps) live in the XDG state directory.

What Settings changes about niri goes to `~/.local/state/quickshell/ringo-shell/niri.kdl`, checked with `niri validate` and included last by `config.kdl`; your own files under `~/.config/niri/` are never written. An `output` block of your own wins over the Display page. Window or screen settings need niri 26.04.

Bluetooth devices that ask for a PIN or passkey (most keyboards) cannot be paired from Settings. Pair them once in a terminal; after that they connect from Settings like any other:

```sh
bluetoothctl
[bluetoothctl]> scan on
[bluetoothctl]> pair AA:BB:CC:DD:EE:FF     # type the code it asks for
[bluetoothctl]> trust AA:BB:CC:DD:EE:FF
```

## Commands

Every panel and every action is reachable from a keybind or a script through `ringo-shell call`:

```sh
ringo-shell call doctor check                      # health report
ringo-shell call nightLight status                 # or: on / off / toggle
ringo-shell call nightLight force low              # or: off / high
ringo-shell call nightLight low 3000               # night temperature, K
ringo-shell call nightLight high 6500              # day temperature, K
ringo-shell call nightLight gamma 0.9              # colour intensity
ringo-shell call quietMode status                  # or: on / off / toggle
ringo-shell call wallpaper status                  # or: next / reload
ringo-shell call wallpaper setMode tile            # or: fill / fit / spread / stretch
ringo-shell call wallpaper slideshow on            # or: off / toggle
ringo-shell call wallpaper interval 30             # minutes
ringo-shell call notify post "Summary" "Body" "icon-name" 1
ringo-shell call appLauncher mode tmux             # or: apps / files / windows / projects
ringo-shell call settings page display             # any page by its name
ringo-shell call qr clipboard                      # the clipboard as a QR code
ringo-shell call cliphist toggle                   # or: wipe / pause
ringo-shell call brightness step 5                 # or: up / down
ringo-shell call media playPause                   # or: next / prev / stop
ringo-shell call lock lock
```

`controlCenter`, `miniDashboard`, `appLauncher`, `wallpaperSwitcher`, `powerMenu`, `recordMenu`, `keybinds`, `settings`, `calendar` and `weather` each take `toggle`, `open` or `hide` (`settings page <name>` opens one page); `airplaneMode` takes `on`, `off`, `toggle` or `status`.

The lock screen is an `ext-session-lock` surface: `Super+Alt+L` locks. niri keeps the session locked even if the shell crashes or reloads; `ringo-shell` starts it again within a second and it comes back locked. Should it ever give up (five failed starts in a row), `Super+Alt+L` starts it from the locked screen. The state file keeps which boot and login session is locked, so a fresh login after a reboot is not. After repeated wrong passwords the lock screen shows PAM's own message, such as a `pam_faillock` lockout. PAM is the only way to dismiss it.

## Launcher

Tab goes from apps to open windows (Ctrl+W closes one), projects (each folder in `~/Projects` opens as a tmux session of its name) and running tmux sessions. A session opens in the terminal that already shows tmux, else in a new one. Apps you use often come first. The apps list also holds tools: copy text from the screen (OCR), scan or show a QR code, download a copied link, send files with croc.

## Keybinds

[`docs/KEYBINDS.md`](docs/KEYBINDS.md) lists every binding in `~/.config/niri/keybinds.kdl` next to the shell command it runs. It is generated by `scripts/gen-keybinds-doc.sh`, which has a `--check` mode (also run by CI) that fails when the document goes stale.

## Layout

| Path | What lives there |
| :--- | :--- |
| `home/` | GNU Stow package: `~/.config/{niri,ringo-shell,foot,tmux,fish,gtk-3.0,…}` and `~/.local/bin` |
| `home/.local/bin/ringo-shell` | Launcher and IPC client |
| `scripts/`, `docs/` | Documentation generator and its output |
| `install.sh`, `pkg.txt` | Installer and package manifest |
| `AGENTS.md` | Repository guidelines (architecture, conventions, how to verify) |

## Related Configurations

Other configurations from the same setup: [mpv](https://github.com/KabosuNeko/mpv) ·
[Firefox](https://github.com/KabosuNeko/YuzuFox) ·
[neovim](https://github.com/KabosuNeko/nvim)

## License

MIT — see [LICENSE](LICENSE).
