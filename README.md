<div align="center">
  <img src="https://github.com/user-attachments/assets/ac1d9feb-5fda-4bac-ae40-bacb5d0beb46" alt="Ringo Logo" width="160" />
  <h1>Ringo</h1>
  <p><b>A clean, distraction-free Niri desktop driven by a native C++ Quickshell island.</b></p>
  <p>
    <a href="https://github.com/YaLTeR/niri"><img src="https://img.shields.io/badge/Compositor-Niri-5e81ac?style=flat-square" alt="Niri" /></a>
    <a href="https://git.outfoxxed.me/quickshell/quickshell"><img src="https://img.shields.io/badge/Shell-Quickshell-b48ead?style=flat-square" alt="Quickshell" /></a>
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

One Quickshell process is the whole shell: bar, launcher, notification daemon, clipboard history, control center, mini dashboard, OSDs, lock screen, polkit agent and wallpaper. A C++ backend (`IslandBackend`) talks to D-Bus directly and runs a layer-shell wallpaper client **inside that process**; the night light is [`wlsunset`](https://git.sr.ht/~kennylevinsen/wlsunset), spawned and watched by the backend.

## Core Components

- **Compositor** — [Niri](https://github.com/YaLTeR/niri), scrollable tiling.
- **Shell** — `ringo-shell`, QML on Quickshell, plus the `IslandBackend` Qt module.
- **Wallpaper** — `fill`, `fit`, `stretch`, `tile` or `spread`; decoded by Qt and drawn in-process by the layer-shell engine.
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
./install.sh --rollback                                   # restore the previous backend plugin
```

It installs `yay` and the `pkg.txt` packages, deploys the dotfiles with GNU Stow, and builds the backend into `~/.config/ringo-shell/IslandBackend/` (the previous build is kept in `.backup/` before it is replaced).

Stow refuses to replace files it does not own, so the deploy is simulated with `stow -n` first: if you already have a hand-written `~/.config/niri/config.kdl`, the installer stops, names every conflicting file and changes nothing. Move them aside (or copy in only what you want) and run it again.

## Maintenance

```sh
cd ~/Ringo && git pull && stow --restow --no-folding -t ~ home   # update + re-link
cd ~/Ringo && stow -n -t ~ home                                  # preview
cd ~/Ringo && stow -D -t ~ home                                  # unlink (your files stay)
```

Building the backend by hand:

```sh
cmake -S ringo-shell -B ringo-shell/build -DCMAKE_BUILD_TYPE=Release
cmake --build ringo-shell/build -j"$(nproc)"
# copy libIslandBackend.so, libIslandBackendPlugin.so, qmldir, IslandBackend.qmltypes
# into ~/.config/ringo-shell/IslandBackend/
```

## Configuration

`~/.config/ringo-shell/config.jsonc` is the shell's configuration. It is watched, so saving applies immediately; so is everything under `~/.config/niri/`. JSONC line/block comments and trailing commas are supported, and Settings preserves them when writing.

| Key | Default | What it does |
| :--- | :--- | :--- |
| `displayPicture` | `~/.pfp.png` | Avatar in the control center and lock screen |
| `clockFormat` | `hh:mm` | Clock format on the bar |
| `pillTopMargin` / `pillBottomMargin` | `9` / `26` | Vertical margins of the island |
| `textFontFamily` / `nerdFontFamily` | `Maple Mono NF` | Text and icon fonts |
| `pillScale` / `dpiScale` | `1.0` / `1.4` | Island scale and global DPI multiplier |
| `notificationDisplayTime` | `3000` | Toast duration, ms |
| `maxNotificationsInStack` | `20` | Notification history depth |
| `avoidDuplicateNotifications` | `true` | Collapse repeats into `(n)` |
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

Runtime toggles (night light on/off and force, wallpaper mode, slideshow on/off) live in the XDG state directory. Settings rows that edit notification or idle policy write back to this file.

## Commands

Every panel and every backend action is reachable from a keybind or a script through `ringo-shell call`:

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
ringo-shell call cliphist toggle                   # or: wipe
ringo-shell call brightness step 5                 # or: up / down
ringo-shell call media playPause                   # or: next / prev / stop
ringo-shell call lock lock
```

`controlCenter`, `miniDashboard`, `appLauncher`, `wallpaperSwitcher`, `powerMenu`, `recordMenu`, `keybinds`, `settings`, `calendar` and `weather` each take `toggle`, `open` or `hide` (`settings page <name>` opens a sub-page); `airplaneMode` takes `on`, `off`, `toggle` or `status`.

The lock screen is an `ext-session-lock` surface: niri keeps the session locked even if the shell crashes or reloads, and the restarted shell locks again (the boot and login session that is locked are kept in the state file, so a fresh login after a reboot is not locked). After repeated wrong passwords the lock screen shows PAM's own message, such as a `pam_faillock` lockout. PAM is the only way to dismiss it.

## Keybinds

[`docs/KEYBINDS.md`](docs/KEYBINDS.md) lists every binding in `~/.config/niri/keybinds.kdl` next to the shell command it runs. It is generated by `scripts/gen-keybinds-doc.sh`, which has a `--check` mode (also run by CI) that fails when the document goes stale.

## Layout

| Path | What lives there |
| :--- | :--- |
| `home/` | GNU Stow package: `~/.config/{niri,ringo-shell,foot,fish,gtk-3.0,…}` and `~/.local/bin` |
| `ringo-shell/backend/` | C++ controllers and models (`IslandBackend`) |
| `ringo-shell/backend/engines/` | Vendored wallpaper engine, adapted to run in-process |
| `home/.local/bin/ringo-shell` | Launcher and IPC client |
| `scripts/`, `docs/` | Documentation generator and its output |
| `install.sh`, `pkg.txt` | Installer and package manifest |
| `AGENTS.md` | Repository guidelines (architecture, conventions, how to verify) |

## Credits

| Component | Author | License | Where |
| :--- | :--- | :--- | :--- |
| [wawa](https://codeberg.org/sewn/wawa) | sewn | MIT | `ringo-shell/backend/engines/wallpaper/` — layer-shell wallpaper renderer |

Its license text ships with the code: `ringo-shell/backend/engines/wallpaper/LICENSE`.

## Related Configurations

Other configurations from the same setup: [mpv](https://github.com/KabosuNeko/mpv) ·
[Firefox](https://github.com/KabosuNeko/YuzuFox) ·
[wallpapers](https://github.com/KabosuNeko/Wallpapers) ·
[neovim](https://github.com/KabosuNeko/nvim)

## License

MIT — see [LICENSE](LICENSE).
