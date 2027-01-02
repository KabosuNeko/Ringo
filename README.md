<div align="center">

<img src="https://github.com/user-attachments/assets/ac1d9feb-5fda-4bac-ae40-bacb5d0beb46" alt="Ringo logo" width="160" />

# Ringo

### *One bar, and everything grows out of it.*

<p>
  <img src="https://img.shields.io/badge/Arch_Linux-1793D1?style=for-the-badge&logo=archlinux&logoColor=white" alt="Arch Linux" />
  <img src="https://img.shields.io/badge/niri-26.04-5e81ac?style=for-the-badge&logo=wayland&logoColor=white" alt="niri 26.04" />
  <img src="https://img.shields.io/badge/dux--qt--runtime-QML-41cd52?style=for-the-badge&logo=qt&logoColor=white" alt="dux-qt-runtime" />
  <img src="https://img.shields.io/badge/pywal16-colours-e06c9f?style=for-the-badge&logo=python&logoColor=white" alt="pywal16" />
</p>
<p>
  <a href="https://github.com/KabosuNeko/Ringo/actions/workflows/build.yml"><img src="https://img.shields.io/github/actions/workflow/status/KabosuNeko/Ringo/build.yml?style=flat-square&label=checks&color=41cd52" alt="checks" /></a>
  <img src="https://img.shields.io/github/last-commit/KabosuNeko/Ringo?style=flat-square&color=5ec8e5" alt="last commit" />
  <img src="https://img.shields.io/github/stars/KabosuNeko/Ringo?style=flat-square&color=f2b134" alt="stars" />
</p>

An Arch Linux desktop on Wayland: **niri** for scrollable tiling, and **ringo-shell**, one QML process that draws the bar,
control center, launcher, notifications, clipboard, wallpaper, lock screen and Settings.<br/>
**Every colour follows the wallpaper.**

<img src="https://github.com/user-attachments/assets/9674b95c-a828-4a0b-b75c-f33eb45afe86" alt="Ringo desktop: terminals tiled under the bar, scrolling between columns, then the overview" width="100%" />

[Features](#features) - [Install](#install) - [Good to know](#good-to-know) - [Keys](#keys) - [Configuration](#configuration) - [Commands](#commands) - [Credits](#credits) - [Hacking](#hacking)

</div>

## Features

<table>
<tr>
<td width="50%" valign="top">

#### Control center
<img src="https://github.com/user-attachments/assets/ffd3e6fe-b7fc-412f-b1aa-1c007f569dea" alt="Control center opening out of the bar" width="100%" />

<kbd>Super</kbd> <kbd>Ctrl</kbd> <kbd>C</kbd>: media, Wi-Fi, Bluetooth, power profile, quiet mode, keep awake, night light, volume, brightness and notifications.

</td>
<td width="50%" valign="top">

#### Settings
<img src="https://github.com/user-attachments/assets/d85fd332-c2e1-4e7b-b6c3-5215edb3a450" alt="Settings window going through its pages" width="100%" />

<kbd>Super</kbd> <kbd>Ctrl</kbd> <kbd>S</kbd>: 16 pages, from networks and screens to window gaps and updates. A floating window you can move and resize.

</td>
</tr>
<tr>
<td width="50%" valign="top">

#### Launcher
<img src="https://github.com/user-attachments/assets/86a2643e-90c0-46b5-b509-fa36902f3c2f" alt="Launcher finding Firefox, calculating, listing windows and projects" width="100%" />

<kbd>Super</kbd> <kbd>D</kbd>: apps, files, tools and a calculator; <kbd>Tab</kbd> goes to open windows, projects and tmux sessions.

</td>
<td width="50%" valign="top">

#### Wallpaper picker
<img src="https://github.com/user-attachments/assets/96656055-70fc-4f78-a759-f61220903f3d" alt="Picking wallpapers; the terminal and the bar take each one's colours" width="100%" />

<kbd>Super</kbd> <kbd>Ctrl</kbd> <kbd>W</kbd>: pick a picture and the shell, the terminal, GTK, Qt and Firefox take its colours.

</td>
</tr>
<tr>
<td width="50%" valign="top">

#### Scrollable tiling
<img src="https://github.com/user-attachments/assets/266f41eb-2873-4abc-af70-102186896019" alt="Columns resized, stacked, maximized and floated" width="100%" />

niri's columns on an endless strip: <kbd>Super</kbd> <kbd>R</kbd> changes the width, <kbd>Super</kbd> <kbd>[</kbd> stacks, <kbd>Super</kbd> <kbd>F</kbd> maximizes, <kbd>Super</kbd> <kbd>O</kbd> shows everything.

</td>
<td width="50%" valign="top">

#### Notifications and OSD
<img src="https://github.com/user-attachments/assets/d0fcb7a8-43cb-4aa7-bc57-d61a608967f2" alt="Two notifications and the volume display in the bar" width="100%" />

Volume and brightness show inside the bar. A popup is one line there; point at it and it opens into a card and waits. An arrow means it has buttons. Critical ones open by themselves. Popups can go to a corner instead. Quiet mode holds popups, by hand, at night or while recording.

</td>
</tr>
<tr>
<td width="50%" valign="top">

#### Clipboard history
<img src="https://github.com/user-attachments/assets/0f2bb2cd-cba8-4204-94cf-258cb7b3d58d" alt="Clipboard history with text and an image" width="100%" />

<kbd>Super</kbd> <kbd>V</kbd>: text and images, with search. It can be paused; <kbd>Super</kbd> <kbd>Shift</kbd> <kbd>C</kbd> twice clears it.

</td>
<td width="50%" valign="top">

#### Lock screen
<img src="https://github.com/user-attachments/assets/7a060c67-e51f-4ab6-90a8-acf5918a1226" alt="Lock screen with a password being typed" width="100%" />

<kbd>Super</kbd> <kbd>Alt</kbd> <kbd>L</kbd>: the wallpaper blurred, time, media and a notification count. Password, or a finger too with <code>fprintd</code>.

</td>
</tr>
</table>

- **Launcher**: fuzzy matching, and apps you use often come first. Type `12*7` to calculate, an address to open it, or
  start with `?` to search the web (offered too when nothing matches). Tools: text or a QR code from the screen, the
  clipboard as a QR code, video or audio from a copied link, files to another computer with croc, window opacity.
  A project opens as a tmux session of its name, in the terminal that already shows tmux if there is one.
- **Settings**: network (DNS, IP, VPN, saved networks), Bluetooth, audio, displays (scale, position, refresh rate, night
  light), input, power (lid, idle times, charge limit), appearance, bar, panels, windows, notifications, apps, capture,
  account, updates and system (backup, clean up, health).
- **Palette**: pywal16 reads the wallpaper, the shell lifts the accents to stay readable, then colours itself, niri, foot, fish,
  GTK 3, GTK 4, Qt, Firefox, nvim, btop and Equicord. Preset themes and an accent of your own too. Open apps change at once;
  libadwaita ones (Files, File Roller) when they are next started.
- **Firefox**: vertical tabs, the buttons and the address box share one sidebar (<kbd>Ctrl</kbd> <kbd>Alt</kbd> <kbd>Z</kbd> hides it, the
  left edge calls it back), and <kbd>Ctrl</kbd> <kbd>L</kbd> opens the address bar as a launcher. It lives in [`firefox/`](firefox).
- **Capture**: niri's own screenshots on <kbd>Print</kbd>, with a delay or as JPEG if you want; <kbd>Super</kbd> <kbd>F11</kbd> records with wl-screenrec, a
  screen or a region.
- **More panels**: calendar, weather, a mini dashboard, a power menu, a searchable list of keys, and polkit's password prompt.

## Install

Needs Arch Linux or an Arch-based distro. niri 26.04 for the window and screen settings.

```bash
git clone https://github.com/KabosuNeko/Ringo.git ~/Ringo
cd ~/Ringo && ./install.sh
```

`install.sh` asks before each step: yay, the packages in [`pkg.txt`](pkg.txt), `asusctl` on an ASUS laptop, the dotfiles via GNU Stow, the GTK theme,
the Bibata cursor, Maple Mono NF, Thunar's look, default apps, Firefox, system services (NetworkManager, Bluetooth, the [ly](https://github.com/fairyglade/ly) login screen) and
building `~/.local/bin/qs`, the command that runs the shell. If a file of yours is in the way, it names every conflict and
stops before linking anything.

```bash
./install.sh --dry-run --non-interactive --profile core   # print the plan, change nothing
./install.sh --profile core                               # skip the optional extras
./install.sh --yes                                        # yes to every question
```

The Firefox steps come with the full profile. [YuzuFox](https://github.com/KabosuNeko/YuzuFox) (privacy, speed, uBlock Origin)
is system-wide: it applies to **every Firefox profile on the machine**. The theme is linked into each profile; a
`userChrome.css` or `userContent.css` of yours is kept as `.bak`, and a `user.js` of yours is left alone. For the colours, install the
[Pywalfox](https://addons.mozilla.org/firefox/addon/pywalfox/) add-on and restart Firefox once.

> [!TIP]
> Update later with `ringo-update`, or from the Updates page in Settings. It pulls, names packages Ringo newly needs and links new files;
> with uncommitted changes in the repo it stops and changes nothing.

<details>
<summary><b>Updating from an old version</b></summary>

Coming from a version whose `config.jsonc` was a link into the repo: turn it into your own file before the `git pull`, or the pull takes your settings away.

```sh
cd ~/Ringo && cp --remove-destination home/.config/ringo-shell/config.jsonc ~/.config/ringo-shell/config.jsonc
git checkout home/.config/ringo-shell/config.jsonc
```

Coming from a version that ran on Quickshell: install the new packages and build `qs` once, then restart the shell.

```sh
sudo pacman -S --needed dux-qt-runtime brightnessctl gcc
~/Ringo/home/.local/bin/ringo-update qs
```

</details>

<details>
<summary><b>Uninstall</b></summary>

```bash
cd ~/Ringo && stow -D -t ~ home   # removes the links; your own files stay
rm ~/.local/bin/qs
find ~/.mozilla/firefox ~/.config/mozilla/firefox -lname "$HOME/Ringo/firefox/*" -delete 2>/dev/null   # Firefox theme
rm -r ~/.local/share/icons/Reversal-Ringo ~/.local/share/icons/Reversal-Ringo-b ~/.local/share/themes/Ringo-b
```

Rename a Firefox `.bak` back to get your own file again. `sudo pacman -Rns yuzufox-git` takes YuzuFox out of every profile, and
`pywalfox uninstall` its native host. Packages and enabled services stay as they are.

</details>

## Good to know

1. **Your settings are yours**: `~/.config/ringo-shell/config.jsonc` is a copy git ignores, so pulling updates never conflicts with it.
2. **Saving applies**: the shell and niri both watch their files. Settings writes the same file and keeps your comments.
3. **niri's files are never written by the shell.** What Settings changes goes to `~/.local/state/quickshell/ringo-shell/niri.kdl`,
   checked with `niri validate` first. An `output` block of your own wins over the Display page.
4. **The lock holds**: niri keeps the session locked even if the shell crashes, and `ringo-shell` comes back, still locked,
   within a second. If it ever gives up, <kbd>Super</kbd> <kbd>Alt</kbd> <kbd>L</kbd> starts it again from the locked screen.
5. **Something off?** `ringo-shell call doctor check` lists missing tools and files.

<details>
<summary><b>Bluetooth keyboards and other devices that ask for a PIN</b></summary>

Bluetooth devices that ask for a PIN or passkey (most keyboards) cannot be paired from Settings. Pair them once in a terminal; after that they connect from Settings like any other:

```sh
bluetoothctl
[bluetoothctl]> scan on
[bluetoothctl]> pair AA:BB:CC:DD:EE:FF     # type the code it asks for
[bluetoothctl]> trust AA:BB:CC:DD:EE:FF
```

</details>

## What's in the box

| Part | Job |
|---|---|
| **[niri](https://github.com/YaLTeR/niri)** | Compositor: scrollable tiling, blur, shadows, overview, screenshots |
| **ringo-shell** | Everything you see around the windows, in plain QML and JavaScript on [dux-qt-runtime](https://github.com/duxlabs-dev/dux-qt-runtime) |
| **[pywal16](https://github.com/eylles/pywal16)** | Palette from the wallpaper, with templates for niri, foot, GTK, Qt and Equicord; pywalfox takes it to Firefox |
| **[wlsunset](https://git.sr.ht/~kennylevinsen/wlsunset)** | Night light that follows the sun, started and watched by the shell |
| **[foot](https://codeberg.org/dnkl/foot), fish, tmux** | Terminal, shell, sessions |
| **[fastfetch](https://github.com/fastfetch-cli/fastfetch)** | System summary, with an apple |
| **cliphist, wl-screenrec** | Clipboard history, screen recording |
| **WirePlumber** | A headset you plug in becomes the output |
| **fcitx5** | Input methods |

## Keys

| Key | Action | Key | Action |
|---|---|---|---|
| <kbd>Super</kbd> <kbd>Enter</kbd> | foot | <kbd>Super</kbd> <kbd>O</kbd> | Overview |
| <kbd>Super</kbd> <kbd>B</kbd> / <kbd>E</kbd> | Firefox / Thunar | <kbd>Super</kbd> <kbd>H</kbd> / <kbd>L</kbd> | Column left / right |
| <kbd>Super</kbd> <kbd>D</kbd> | Launcher | <kbd>Super</kbd> <kbd>J</kbd> / <kbd>K</kbd> | Window down / up |
| <kbd>Super</kbd> <kbd>V</kbd> | Clipboard history | <kbd>Super</kbd> <kbd>Ctrl</kbd> <kbd>H</kbd> / <kbd>L</kbd> | Move the column |
| <kbd>Super</kbd> <kbd>Ctrl</kbd> <kbd>C</kbd> | Control center | <kbd>Super</kbd> <kbd>R</kbd> | Next column width |
| <kbd>Super</kbd> <kbd>Ctrl</kbd> <kbd>S</kbd> | Settings | <kbd>Super</kbd> <kbd>F</kbd> | Maximize the column |
| <kbd>Super</kbd> <kbd>Ctrl</kbd> <kbd>W</kbd> | Wallpaper picker | <kbd>Super</kbd> <kbd>Space</kbd> | Float / tile |
| <kbd>Super</kbd> <kbd>Ctrl</kbd> <kbd>B</kbd> | Mini dashboard | <kbd>Super</kbd> <kbd>W</kbd> | Column as tabs |
| <kbd>Super</kbd> <kbd>`</kbd> | Scratchpad terminal | <kbd>Super</kbd> <kbd>Q</kbd> | Close |
| <kbd>Super</kbd> <kbd>Alt</kbd> <kbd>R</kbd> / <kbd>O</kbd> | Projects in tmux / sessions | <kbd>Super</kbd> <kbd>1</kbd> ... <kbd>9</kbd> | Workspace |
| <kbd>Super</kbd> <kbd>Shift</kbd> <kbd>T</kbd> | Copy text from the screen (OCR) | <kbd>Print</kbd> | Screenshot |
| <kbd>Super</kbd> <kbd>Shift</kbd> <kbd>P</kbd> | Power menu | <kbd>Super</kbd> <kbd>F11</kbd> | Start / stop recording |
| <kbd>Super</kbd> <kbd>Alt</kbd> <kbd>L</kbd> | Lock | <kbd>Super</kbd> <kbd>/</kbd> | Every key, searchable |

The full list, generated from `keybinds.kdl`, is in [`docs/KEYBINDS.md`](docs/KEYBINDS.md).

## Configuration

Settings covers all of it; `~/.config/ringo-shell/config.jsonc` is the same thing by hand. Comments and trailing commas are fine.

<details>
<summary><b>The keys most people want</b></summary>

| Key | Default | What it does |
| :--- | :--- | :--- |
| `displayPicture` | `~/.pfp.png` | Avatar on the dashboard. Settings > Account points it at a copy in the state directory and never writes to `~/.pfp.png` |
| `clockFormat` | `hh:mm` | Clock format on the bar |
| `pillTopMargin` / `pillBottomMargin` | `9` / `26` | Vertical margins of the island |
| `textFontFamily` / `nerdFontFamily` | `Maple Mono NF` | Text and icon fonts |
| `pillScale` / `dpiScale` | `1.0` / `1.0` | Island scale and global DPI multiplier |
| `textSize` | `12` | Text in the shell, 11 to 14 px |
| `surfaceOpacity` | `0.8` | The bar and the panels, 0.7 to 1 |
| `reduceMotion` | `false` | No animations in the shell or in niri |
| `notificationPosition` | `island` | Or `top-left`, `top-right`, `bottom-left`, `bottom-right` |
| `notificationWidth` / `notificationCount` | `380` / `3` | Popup width, opened; how many at once in a corner |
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
| `idleDimSeconds` / `idleLockSeconds` | `600` / `900` | When the screen dims and the lock screen appears |
| `idleScreenOffSeconds` / `idleSuspendSeconds` | `1800` / `3600` | When monitors power off; `0` disables auto-suspend |
| `shotDelay` / `shotFormat` | `0` / `png` | Seconds before a screenshot; `png` or `jpeg` |
| `shotPointer` / `shotCopy` / `shotNotify` | `true` | The pointer in the picture, a copy on the clipboard, a notification |
| `lockFingerprint` | `false` | Unlock with a finger next to the password; needs `fprintd` and `fprintd-enroll` |

Every key is at the top of [`Config.qml`](home/.config/ringo-shell/Config.qml).

</details>

## Commands

Every panel and action can be called from a script or a keybind:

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

## Credits

[niri](https://github.com/YaLTeR/niri); [Quickshell](https://quickshell.org) and its fork
[dux-qt-runtime](https://github.com/duxlabs-dev/dux-qt-runtime), which takes the same QML and uses much less memory;
[pywal16](https://github.com/eylles/pywal16) for the colours; [Reversal](https://github.com/yeyushengfan258/Reversal-icon-theme) for the icons and
[Bibata](https://github.com/ful1e5/Bibata_Cursor) for the cursor; [Pywalfox](https://github.com/Frewacom/pywalfox) for Firefox's colours. On X11 instead?
[Loom](https://github.com/KabosuNeko/Loom) is the same idea on dwm, and where the palette, the GTK theme and the Firefox theme come from.

## Hacking

Read [AGENTS.md](AGENTS.md) first: architecture, conventions, and how to check a change. `scripts/test-all.sh` runs every
check, and CI runs it on each push and pull request.

## License

[MIT](LICENSE), except `done.fish` (the MIT notice at its top) and `firefox/chrome/userChrome.css` ([MPL 2.0](https://mozilla.org/MPL/2.0/)).

<div align="center">

<br/>

<a href="https://github.com/KabosuNeko/mpv"><img src="https://img.shields.io/badge/mpv-config-691f69?style=for-the-badge&logo=mpv&logoColor=white" alt="mpv" /></a>
<a href="https://github.com/KabosuNeko/YuzuFox"><img src="https://img.shields.io/badge/YuzuFox-Firefox-ff7139?style=for-the-badge&logo=firefoxbrowser&logoColor=white" alt="YuzuFox" /></a>
<a href="https://github.com/KabosuNeko/nvim"><img src="https://img.shields.io/badge/Neovim-config-57a143?style=for-the-badge&logo=neovim&logoColor=white" alt="Neovim" /></a>

</div>
