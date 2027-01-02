//@ pragma UseQApplication
// niri calls a covered surface back once a second; past the default 100 ms Qt redraws the whole window for each call
//@ pragma Env QT_WAYLAND_FRAME_CALLBACK_TIMEOUT = 0
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import QtQuick
import QtQuick.Layouts
import Quickshell.Widgets
import Quickshell.Services.Notifications
import Quickshell.Services.Polkit
import Quickshell.Services.UPower
import "battery.js" as Battery
import "system.js" as System
import "outputs.js" as Outputs
import qs.settings

ShellRoot {
  id: root

  function closeOverlays(): void { box.panel = "" }
  function toggle(name: string): void { box.panel = box.panel === name ? "" : name }
  function hide(name: string): void { if (box.panel === name) box.panel = "" }

  IpcHandler {
    target: "cliphist"
    function toggle(): void { root.toggle("cliphist") }
    function open(): void { box.panel = "cliphist" }
    function hide(): void { root.hide("cliphist") }
    function pause(): void { CliphistModel.setPaused(!CliphistModel.paused) }
    function wipe(): void {
      notificationModule.flash("Clipboard", CliphistModel.wipe() ? "Clipboard cleared" : "Press again to clear the history")
    }
  }
  Connections {
    target: CliphistModel
    // "press again" is only true while it is armed
    function onWipeArmedChanged(): void { if (!CliphistModel.wipeArmed) notificationModule.endFlash() }
  }

  IpcHandler {
    target: "controlCenter"
    function toggle(): void { root.toggle("controlCenter") }
    function open(): void { box.panel = "controlCenter" }
    function hide(): void { root.hide("controlCenter") }
  }

  IpcHandler {
    target: "miniDashboard"
    function toggle(): void { root.toggle("miniDashboard") }
    function open(): void { box.panel = "miniDashboard" }
    function hide(): void { root.hide("miniDashboard") }
  }

  function openLauncher(mode: string): void {
    box.panel = "appLauncher"
    appLauncherSlot.item.setMode(mode)
  }

  IpcHandler {
    target: "appLauncher"
    function toggle(): void { box.panel === "appLauncher" ? hide() : open() }
    function open(): void { root.openLauncher(Config.s.launcherMode) }
    function hide(): void { root.hide("appLauncher") }
    // apps, files, windows, projects or tmux; the mode already in view closes
    function mode(name: string): void {
      if (box.panel === "appLauncher" && appLauncherSlot.item.view === name) hide()
      else if (["apps", "files", "windows", "projects", "tmux"].includes(name)) root.openLauncher(name)
    }
    function search(text: string): void {
      root.openLauncher("apps")
      appLauncherSlot.item.setSearchText(text)
    }
    function launch(): void {
      if (appLauncherSlot.item) appLauncherSlot.item.launchSelected()
    }
  }

  IpcHandler {
    target: "wallpaperSwitcher"
    function toggle(): void { root.toggle("wallpaperSwitcher") }
    function open(): void { box.panel = "wallpaperSwitcher" }
    function hide(): void { root.hide("wallpaperSwitcher") }
  }

  IpcHandler {
    target: "wallpaper"
    function set(path: string): void { WallpaperController.apply(path) }
    function reload(): void { WallpaperController.reload() }
    function setMode(mode: string): void { WallpaperController.setMode(mode) }
    function next(): void { WallpaperController.nextSlide() }
    function slideshow(state: string): void {
      if (state === "toggle")
        WallpaperController.slideshowEnabled = !WallpaperController.slideshowEnabled
      else
        WallpaperController.slideshowEnabled = (state === "on" || state === "true" || state === "1")
    }
    function interval(minutes: int): void { WallpaperController.slideshowIntervalMinutes = minutes }
    function status(): string {
      return `${WallpaperController.mode} ${WallpaperController.path}`
        + (WallpaperController.slideshowEnabled ? ` · slideshow ${WallpaperController.slideshowIntervalMinutes}m` : "")
    }
  }

  IpcHandler {
    target: "nightLight"
    function toggle(): void { NightLightController.enabled = !NightLightController.enabled }
    function on(): void { NightLightController.enabled = true }
    function off(): void { NightLightController.enabled = false }
    function force(mode: string): void { NightLightController.setForce(mode) }
    function low(kelvin: int): void {
      Config.setNightLight(kelvin, Config.s.nightLightHighTemperature, Config.s.nightLightGamma)
    }
    function high(kelvin: int): void {
      Config.setNightLight(Config.s.nightLightLowTemperature, kelvin, Config.s.nightLightGamma)
    }
    function gamma(value: real): void {
      Config.setNightLight(Config.s.nightLightLowTemperature, Config.s.nightLightHighTemperature, value)
    }
    function status(): string {
      const where = `${NightLightController.locationExplicit ? "pinned" : "auto"} `
        + `${NightLightController.latitude.toFixed(2)},${NightLightController.longitude.toFixed(2)}`
      return NightLightController.active
        ? `${NightLightController.temperature}K · ${where}`
        : (NightLightController.error !== "" ? "error: " + NightLightController.error : "off")
    }
  }

  IpcHandler {
    target: "quietMode"
    function toggle(): void { Notifier.dndEnabled = !Notifier.dndEnabled }
    function on(): void { Notifier.dndEnabled = true }
    function off(): void { Notifier.dndEnabled = false }
    function status(): string { return Notifier.quiet ? "on" : "off" }
  }

  IpcHandler {
    target: "airplaneMode"
    function toggle(): void { ccButtons.setAirplaneMode(!ccButtons.airplaneMode) }
    function on(): void { ccButtons.setAirplaneMode(true) }
    function off(): void { ccButtons.setAirplaneMode(false) }
    function status(): string { return ccButtons.airplaneMode ? "on" : "off" }
  }

  IpcHandler {
    target: "keybinds"
    function toggle(): void { root.toggle("keybinds") }
    function open(): void { box.panel = "keybinds" }
    function hide(): void { root.hide("keybinds") }
    function search(query: string): void {
      box.panel = "keybinds"
      keybindSlot.item.searchQuery = query
    }
  }

  IpcHandler {
    target: "doctor"
    function check(): string { return root.doctorReport() }
  }

  // Scripts bound to keybinds post through here instead of spawning notify-send.
  IpcHandler {
    target: "notify"
    function post(summary: string, body: string, icon: string, urgency: int): void {
      Notifier.post(summary, body, icon, "Ringo", urgency)
    }
    // the popup goes, the history keeps it
    function hide(): void { notificationModule.advance() }
  }

  IpcHandler {
    target: "powerMenu"
    function toggle(): void { root.toggle("powerMenu") }
    function open(): void { box.panel = "powerMenu" }
    function hide(): void { root.hide("powerMenu") }
  }

  IpcHandler {
    target: "settings"
    function toggle(): void { root.settingsOpen ? hide() : open() }
    function open(): void { root.openSettings(root.settingsPage) }
    function hide(): void { root.settingsOpen = false }
    function page(name: string): void { root.openSettings(name) }
  }

  property bool settingsOpen: false
  property string settingsPage: ""
  function openSettings(page: string): void {
    root.closeOverlays()
    settingsPage = page
    settingsOpen = true
  }
  LazyLoader {
    active: root.settingsOpen
    SettingsWindow {
      pageId: root.settingsPage
      onPageRequested: id => root.settingsPage = id
      onCloseRequested: root.settingsOpen = false
    }
  }

  // text, a link or a croc code for a phone or another computer to scan
  property var qr: null
  LazyLoader {
    active: root.qr !== null
    FloatingWindow {
      title: "Ringo QR"
      color: Theme.bg
      implicitWidth: 420
      implicitHeight: 230
      onVisibleChanged: if (!visible) root.qr = null
      Item {
        anchors { fill: parent; margins: 16 }
        focus: true
        Keys.onEscapePressed: root.qr = null
        QrCode { anchors.fill: parent; text: root.qr?.text ?? ""; hint: root.qr?.hint ?? "" }
      }
    }
  }
  IpcHandler {
    target: "qr"
    function show(text: string, hint: string): void { root.closeOverlays(); root.qr = { text: text, hint: hint } }
    function clipboard(): void { clipboardText.running = true }
    function hide(): void { root.qr = null }
  }
  Process {
    id: clipboardText
    command: ["wl-paste", "--no-newline", "--type", "text"]
    stdout: StdioCollector { id: clipboardOut }
    onExited: {
      if (clipboardOut.text === "") Notifier.post("No text in the clipboard", "", "dialog-information")
      else root.qr = { text: clipboardOut.text, hint: "The clipboard: scan with a phone camera to open or copy it there" }
    }
  }

  IpcHandler {
    target: "volume"
    function up(): void { volumeModule.step(0.02) }
    function down(): void { volumeModule.step(-0.02) }
  }

  IpcHandler {
    target: "recordMenu"
    function toggle(): void { root.toggle("recordMenu") }
    function open(): void { box.panel = "recordMenu" }
    function hide(): void { root.hide("recordMenu") }
  }

  IpcHandler {
    id: calendarIpc
    target: "calendar"
    function toggle(): void { calendarPopup.shown = !calendarPopup.shown; weatherPopup.shown = false }
    function open(): void { calendarPopup.shown = true; weatherPopup.shown = false }
    function hide(): void { calendarPopup.shown = false }
  }

  IpcHandler {
    id: weatherIpc
    target: "weather"
    function toggle(): void { weatherPopup.shown = !weatherPopup.shown; calendarPopup.shown = false }
    function open(): void { weatherPopup.shown = true; calendarPopup.shown = false }
    function hide(): void { weatherPopup.shown = false }
  }

  IpcHandler {
    target: "lock"
    // No unlock() here: only LockScreen.qml's PAM path may dismiss the lock.
    function lock(): void { LockController.lock() }
  }

  IpcHandler {
    target: "media"
    function playPause(): void { Media.playPause() }
    function next(): void { Media.next() }
    function prev(): void { Media.prev() }
    function stop(): void { Media.stop() }
  }

  IpcHandler {
    target: "brightness"
    function up(): void { BrightnessController.step(2) }
    function down(): void { BrightnessController.step(-2) }
    function step(delta: real): void { BrightnessController.step(delta) }
  }

  // needed: false means the feature that uses the tool degrades gracefully
  readonly property var doctorToolChecks: [
    { name: "niri",              needed: true,  why: "compositor" },
    { name: "wal",               needed: true,  why: "palette generation" },
    { name: "cliphist",          needed: true,  why: "clipboard history" },
    { name: "wl-copy",           needed: true,  why: "clipboard writes" },
    { name: "wl-paste",          needed: true,  why: "clipboard watcher" },
    { name: "foot",              needed: false, why: "default terminal" },
    { name: "wl-screenrec",      needed: false, why: "screen recording" },
    { name: "brightnessctl",     needed: false, why: "screen brightness" },
    { name: "curl",              needed: false, why: "weather" },
    { name: "fd",                needed: false, why: "launcher file search" },
    { name: "tmux",              needed: false, why: "launcher projects and sessions" },
    { name: "slurp",             needed: false, why: "region recording and screen tools" },
    { name: "grim",              needed: false, why: "OCR, QR and delayed or JPEG screenshots" },
    { name: "tesseract",         needed: false, why: "OCR" },
    { name: "zbarimg",           needed: false, why: "QR scanning" },
    { name: "qrencode",          needed: false, why: "QR codes" },
    { name: "yt-dlp",            needed: false, why: "link downloads" },
    { name: "croc",              needed: false, why: "sending files" },
    { name: "checkupdates",      needed: false, why: "update count" },
    { name: "nmcli",             needed: false, why: "Ethernet/VPN controls" },
    { name: "pywalfox",          needed: false, why: "Firefox colours" },
    { name: "fcitx5",            needed: false, why: "input method" },
    { name: "canberra-gtk-play", needed: false, why: "sound events" }
  ]

  // The report must answer an IPC call at once, so what it needs from the disk is
  // looked up at startup and again after every report.
  Process {
    id: doctorLookup
    property var missing: []
    running: true
    command: ["sh", "-c", `for name; do
        case $name in /*) [ -e "$name" ] ;; *) command -v "$name" >/dev/null ;; esac || echo "$name"
      done`, "sh", WallpaperController.colorsPath, StateStore.path, ...root.doctorToolChecks.map(t => t.name)]
    stdout: StdioCollector { onStreamFinished: doctorLookup.missing = text.split("\n") }
  }

  Component.onCompleted: {
    root.checkBattery() // a shell started on a low battery warns now, not at the next 1% drop
    root.reportConfigError()
    WeatherController.refresh()
    WallpaperController.start()
    NightLightController.start()
    NiriSettings.outputs // created here: it writes what niri includes
  }

  function doctorReport(): string {
    const wall = WallpaperController
    const nl = NightLightController
    const missing = doctorLookup.missing
    const absent = needed => doctorToolChecks.filter(t => t.needed === needed && missing.includes(t.name)).map(t => `${t.name} (${t.why})`)
    const required = absent(true)

    const problems = []
    if (required.length > 0) problems.push(required.length + " required tool(s) missing")
    if (wall.error !== "") problems.push("wallpaper: " + wall.error)
    if (nl.enabled && nl.error !== "") problems.push("night light: " + nl.error)
    else if (nl.enabled && !nl.active) problems.push("night light: enabled but wlsunset is not running")
    if (Config.configError !== "") problems.push("settings: " + Config.configError)
    if (BrightnessController.error !== "") problems.push("brightness: " + BrightnessController.error)

    doctorLookup.running = true
    return [
      "Ringo",
      "",
      `[wallpaper] ${wall.mode} · ${wall.path || "(no image)"}`,
      wall.slideshowEnabled ? `  slideshow every ${wall.slideshowIntervalMinutes}m` : null,
      wall.error !== "" ? "  error: " + wall.error : null,
      "",
      `[night light] ${nl.enabled ? "enabled" : "disabled"}` + (nl.force !== "off" ? " · forced " + nl.force : ""),
      "  wlsunset: " + (nl.active ? `active, ${nl.temperature}K` : nl.error !== "" ? "unavailable" : "stopped"),
      `  location: ${nl.locationExplicit ? "pinned" : "auto"} ${nl.latitude.toFixed(2)},${nl.longitude.toFixed(2)}`
        + ` · ${Config.s.nightLightLowTemperature}K night / ${Config.s.nightLightHighTemperature}K day · gamma ${Config.s.nightLightGamma.toFixed(2)}`,
      nl.error !== "" ? "  error: " + nl.error : null,
      "",
      "[files]",
      `  palette: ${missing.includes(wall.colorsPath) ? "missing" : "ok"}  ${wall.colorsPath}`,
      `  state:   ${missing.includes(StateStore.path) ? "absent" : "ok"}  ${StateStore.path}`,
      "",
      `[tools] ${doctorToolChecks.length} checked`,
      "  missing required: " + (required.join(", ") || "none"),
      "  missing optional: " + (absent(false).join(", ") || "none"),
      "",
      "verdict: " + (problems.join(" | ") || "ok")
    ].filter(line => line !== null).join("\n")
  }

  function reportConfigError(): void {
    if (Config.configError.length > 0)
      Notifier.post("Settings", Config.configError, "dialog-error", "Ringo", 2, 5000)
  }
  Connections {
    target: BrightnessController
    function onErrorChanged() {
      if (BrightnessController.error !== "") Notifier.post("Brightness", BrightnessController.error, "dialog-error")
    }
  }
  Connections {
    target: Config
    function onConfigErrorChanged() { root.reportConfigError() }
  }

  // Warn once per discharge as the battery crosses the low and then the critical level; plugging in
  // re-arms both.
  property int batteryWarnedAt: 101
  function checkBattery(): void {
    if (!box.hasBattery) return
    if (box.charging) { root.batteryWarnedAt = 101; return }
    const level = box.batteryLevel
    const mark = Battery.warningMark(level, root.batteryWarnedAt, Config.s.batteryLow, Config.s.batteryCritical)
    if (mark === 0) return
    root.batteryWarnedAt = mark
    const critical = mark === Config.s.batteryCritical
    const action = critical ? Config.s.batteryAction : "none"
    if (action !== "none") batteryActionTimer.restart()
    Notifier.post(critical ? "Battery critical" : "Battery low",
                  level + "% left. Plug in the charger."
                  + (action === "none" ? "" : action === "suspend" ? " Suspending in a minute." : " Shutting down in a minute."),
                  critical ? "battery-caution" : "battery-low", "Ringo", critical ? 2 : 1)
  }
  Timer {
    id: batteryActionTimer
    interval: 60000
    onTriggered: {
      if (box.charging) return
      if (Config.s.batteryAction === "suspend") NiriController.suspend()
      else if (Config.s.batteryAction === "poweroff") NiriController.powerOff()
    }
  }
  Connections {
    target: box
    // hasBattery turns true once UPower has answered, after startup
    function onHasBatteryChanged(): void { root.checkBattery() }
    function onBatteryLevelChanged(): void { root.checkBattery() }
    function onChargingChanged(): void { root.checkBattery() }
  }

  // the content of a panel, once the island has begun to grow
  component LateFade: SequentialAnimation {
    PauseAnimation { duration: Theme.motionInstant }
    NumberAnimation { duration: Theme.motionSlow; easing.type: Theme.easeOut }
  }

  component SliderRow: RowLayout {
    id: slider
    property string icon
    property color iconColor: Theme.fg
    property real fraction // 0.0 - 1.0
    property string valueText
    signal moved(real at)
    Layout.fillWidth: true
    spacing: 12

    Text {
      text: slider.icon
      color: slider.iconColor
      font { family: Theme.nerdFontFamily; pixelSize: Theme.fontLg }
      Behavior on color { ColorAnimation { duration: Theme.motionFast } }
    }

    Rectangle {
      Layout.fillWidth: true
      Layout.preferredHeight: 6
      radius: 3
      color: Theme.bgD
      border.width: 1
      border.color: Theme.cardBorder

      Rectangle {
        width: parent.width * slider.fraction
        height: parent.height
        radius: parent.radius
        color: Theme.accent
        Behavior on width {
          enabled: !sliderMouse.pressed
          NumberAnimation { duration: Theme.motionFast; easing.type: Theme.easeOut }
        }
      }

      MouseArea {
        id: sliderMouse
        anchors.fill: parent
        // the bar is thin: take clicks above and below it too
        anchors.topMargin: -12
        anchors.bottomMargin: -12
        onClicked: mouse => slider.moved(mouse.x / width)
        onPositionChanged: mouse => { if (pressed) slider.moved(mouse.x / width) }
      }
    }

    Text {
      text: slider.valueText
      color: Theme.fg
      font { family: Theme.fontFamily; pixelSize: Theme.fontXs; weight: 600 }
      Layout.minimumWidth: 35
      horizontalAlignment: Text.AlignRight
    }
  }

  readonly property bool weatherUiVisible: weatherPopup.shown || miniDashboardPanel.open
  Binding {
    target: Media
    property: "active"
    value: controlCenterPanel.open
  }

  Binding {
    target: WeatherController
    property: "active"
    value: root.weatherUiVisible
  }
  onWeatherUiVisibleChanged: if (weatherUiVisible) WeatherController.refresh()

  // the island lives on the output that has keyboard focus
  property string focusedOutput: ""
  readonly property var barScreen: {
    const screens = Quickshell.screens
    return screens.find(s => s.name === root.focusedOutput) ?? screens[0] ?? null
  }
  Process {
    id: niriEvents
    property var state: ({ outputs: {} })
    running: true
    command: ["niri", "msg", "--json", "event-stream"]
    stdout: SplitParser {
      onRead: data => {
        const output = Outputs.focusedOutput(data, niriEvents.state)
        if (output) root.focusedOutput = output
      }
    }
    // the stream ends when niri reloads or restarts: reconnect
    onExited: niriEventsRetry.start()
  }
  Timer { id: niriEventsRetry; interval: 2000; onTriggered: niriEvents.running = true }

  PanelWindow {
    id: panelWindow
    screen: root.barScreen
    visible: !LockController.locked
    readonly property bool overlayActive: box.polkitOpen || box.panel !== ""
    WlrLayershell.layer: overlayActive ? WlrLayershell.Overlay : WlrLayershell.Top
    WlrLayershell.namespace: "ringo-shell"
    WlrLayershell.keyboardFocus: !overlayActive ? WlrKeyboardFocus.None
      : !box.polkitOpen && (controlCenterPanel.open || miniDashboardPanel.open) ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.Exclusive
    // one fixed surface: the island morphs inside it, so Wayland never resizes
    readonly property real surfaceWidth: 640
    readonly property real surfaceHeight: 640
    implicitWidth: Math.ceil(surfaceWidth * box.dpi)
    implicitHeight: Math.ceil((box.y + surfaceHeight) * box.dpi)

    anchors {
      top: true
    }

    margins.top: Config.s.pillTopMargin
    exclusiveZone: Config.s.pillBottomMargin
    color: "transparent"

    mask: Region {
      x: box.popoverActive ? 0 : Math.floor(box.x - box.width * (box.dpi - 1) / 2)
      y: box.popoverActive ? 0 : Math.floor(box.y)
      width: box.popoverActive
             ? Math.ceil(panelWindow.surfaceWidth * box.dpi)
             : Math.ceil(box.width * box.dpi)
      height: box.popoverActive
              ? Math.ceil(panelWindow.surfaceHeight * box.dpi)
              : Math.ceil(box.height * box.dpi)
    }

    MouseArea {
      anchors.fill: parent
      visible: box.popoverActive
      acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
      onClicked: {
        root.closeOverlays()
        box.activeOsd = ""
      }
    }

    Rectangle {
      id: box
      anchors.top: parent.top
      anchors.horizontalCenter: parent.horizontalCenter
      opacity: !LockController.locked ? 1 : 0
      visible: opacity > 0
      // the island clips its growing content, like a Dynamic Island
      clip: true
      focus: true

      Keys.onEscapePressed: (event) => {
        root.closeOverlays()
        box.activeOsd = ""
        event.accepted = true
      }

      // the panel in view: "" or the name of its IPC target
      property string panel: ""
      HoverHandler { id: boxHover }

      readonly property var batteryDevice: UPower.displayDevice
      readonly property bool hasBattery: batteryDevice.ready && batteryDevice.isLaptopBattery
                                         && batteryDevice.isPresent
      readonly property bool charging: batteryDevice.state === UPowerDeviceState.Charging
                                       || batteryDevice.state === UPowerDeviceState.FullyCharged
      readonly property int batteryLevel: Math.round(batteryDevice.percentage * 100)
      // "" while UPower has no estimate yet, or the battery rests at its charge limit
      readonly property string batteryTime: {
        const fills = batteryDevice.state === UPowerDeviceState.Charging
        const left = fills ? batteryDevice.timeToFull : batteryDevice.state === UPowerDeviceState.Discharging ? batteryDevice.timeToEmpty : 0
        return left >= 60 ? System.uptime(left) + (fills ? " to full" : " left") : ""
      }
      readonly property string batteryIconColor: !hasBattery || charging || batteryLevel >= 40
        ? Theme.batteryGood
        : batteryLevel >= 20 ? Theme.batteryWarn : Theme.batteryCritical
      readonly property string batteryIcon: Battery.icon(batteryLevel, charging, hasBattery)
      // UPower answers after startup: the first charging value is not a plug event
      property bool batterySettled: false
      onHasBatteryChanged: if (hasBattery) Qt.callLater(() => box.batterySettled = true)

      onChargingChanged: if (batterySettled) showOsd("battery")

      property string activeOsd: "" // volume, brightness, battery
      // the control center shows the change itself
      function showOsd(name: string): void {
        if (panel !== "controlCenter") activeOsd = name
        osdHideTimer.restart()
      }

      Timer {
        id: osdHideTimer
        interval: Config.s.osdDuration
        onTriggered: box.activeOsd = ""
      }

      // 1080p is the reference: 1440p is 1.33x, a 4K logical desktop 2x, smaller stays 1x
      readonly property real dpi: Config.s.dpiScale * Math.max(1, (panelWindow.screen ? panelWindow.screen.height : 1080) / 1080)

      // A password prompt outranks everything on the island: it takes it over and
      // closes the rest (OverlaySlot, toasts and OSDs stay hidden until it is done).
      readonly property bool polkitOpen: polkitAgent.isActive && polkitAgent.flow !== null
      onPolkitOpenChanged: if (polkitOpen) root.closeOverlays()

      readonly property bool popoverActive: panelWindow.overlayActive
          || [cliphistSlot, appLauncherSlot, wallpaperSlot, powerSlot, recordSlot, keybindSlot, polkitSlot].some(slot => slot.closing)
          || controlCenterPanel.opacity > 0 || miniDashboardPanel.opacity > 0

      readonly property real barContentOpacity: !popoverActive && !notificationModule.active && box.activeOsd === "" ? 1 : 0

      readonly property real barWidth: barRow.implicitWidth + (boxHover.hovered && !popoverActive ? 68 : 58) * Config.paddingScale
      readonly property real barHeight: Math.max(barRow.implicitHeight, centerClock.implicitHeight) * Config.s.pillScale + 10
      // not over an open panel: the pointer is there for the panel, which the popup hides
      readonly property bool popupHovered: boxHover.hovered && notificationModule.active && !panelWindow.overlayActive

      // null: the island hugs the bar row
      readonly property var surfaceSize: {
        if (polkitOpen) return Qt.size(420, polkitSlot.openHeight + 28)
        if (activeOsd !== "") return Qt.size(Math.max(200, barWidth), barHeight)
        if (notificationModule.active) return islandPopup.compact
          ? Qt.size(Math.max(barWidth, Math.min(Config.s.notificationWidth - 40, islandPopup.implicitWidth + 28)), barHeight)
          : Qt.size(Config.s.notificationWidth, islandPopup.implicitHeight + 24)
        switch (panel) {
        case "controlCenter": return Qt.size(410, ccColumn.implicitHeight + 20)
        case "cliphist": return cliphistSlot.item?.imgFullPreview ? Qt.size(400, 380) : Qt.size(460, 270)
        case "miniDashboard": return Qt.size(460, 188)
        case "appLauncher": return Qt.size(420, 410)
        case "keybinds": return Qt.size(560, 400)
        case "wallpaperSwitcher": return Qt.size(600, 308)
        case "powerMenu": return Qt.size(400, 90)
        case "recordMenu": return Qt.size(360, 90)
        default: return null
        }
      }

      readonly property real baseWidth: surfaceSize ? surfaceSize.width : barWidth
      readonly property real baseHeight: surfaceSize ? surfaceSize.height : barHeight

      implicitWidth: baseWidth
      implicitHeight: baseHeight
      radius: 20 * Config.s.pillScale
      scale: dpi
      transformOrigin: Item.Top

      border.width: 1
      border.color: Theme.chipBorder

      // a little more solid than the panels: its text is the smallest
      color: Qt.alpha(Theme.bg, Math.min(1, Theme.surfaceOpacity + 0.05))

      // one length for every island resize
      Behavior on implicitHeight {
        NumberAnimation {
          duration: Theme.motionOverlay
          easing.type: Theme.easeOut
        }
      }
      Behavior on implicitWidth {
        NumberAnimation {
          duration: Theme.motionOverlay
          easing.type: Theme.easeOut
        }
      }

      MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton

        onClicked: (mouse) => {
          if (box.polkitOpen) return
          if (box.panel === "") {
            box.panel = mouse.button === Qt.LeftButton ? "controlCenter" : mouse.button === Qt.MiddleButton ? "cliphist" : "miniDashboard"
            return
          }
          const closes = { cliphist: Qt.MiddleButton, miniDashboard: Qt.RightButton, appLauncher: mouse.button }[box.panel] ?? Qt.LeftButton
          if (mouse.button === closes) box.panel = ""
        }
      }

      Connections {
          target: BrightnessController
          function onAdjusted(): void { box.showOsd("brightness") }
      }

      RowLayout {
        id: barRow
        anchors.centerIn: parent
        spacing: 9 * Config.paddingScale
        opacity: box.barContentOpacity
        visible: opacity > 0
        Behavior on opacity {
          enabled: !box.popoverActive
          OpacityAnimator { duration: Theme.motionFast }
        }

        Clock {
          id: centerClock
          fontSize: Theme.fontSm * Config.s.pillScale
          Layout.alignment: Qt.AlignVCenter
        }

        Rectangle {
          visible: Config.s.barDate || Config.s.barWeather
          Layout.preferredWidth: 4
          Layout.preferredHeight: 4
          radius: Theme.radiusXs
          color: Theme.accent
          Layout.alignment: Qt.AlignVCenter
        }

        Text {
          visible: Config.s.barDate
          text: Qt.formatDateTime(clock.date, "ddd MMM d")
          color: Theme.fg4
          font { family: Theme.fontFamily; pixelSize: Theme.fontXs * Config.s.pillScale; weight: 500 }
          Layout.alignment: Qt.AlignVCenter
        }

        WeatherIndicator {
          visible: Config.s.barWeather
          showUnit: false
          Layout.alignment: Qt.AlignVCenter
          onToggleWeather: weatherIpc.toggle()
        }

        Text {
          visible: box.hasBattery && (Config.s.barBatteryAlways || !box.charging && box.batteryLevel <= 20)
          text: box.batteryIcon + " " + box.batteryLevel + "%" + (box.batteryTime && " " + box.batteryTime)
          color: box.batteryIconColor
          font { family: Theme.nerdFontFamily; pixelSize: Theme.fontXs * Config.s.pillScale; weight: 600 }
          Layout.alignment: Qt.AlignVCenter
        }

        Text {
          visible: Config.s.barUpdates && UpdatesController.count > 0
          text: "\udb81\udeb0 " + UpdatesController.count
          color: updatesHover.hovered ? Theme.accent : Theme.fg4
          font { family: Theme.nerdFontFamily; pixelSize: Theme.fontXs * Config.s.pillScale; weight: 600 }
          Layout.alignment: Qt.AlignVCenter
          HoverHandler { id: updatesHover; cursorShape: Qt.PointingHandCursor }
          TapHandler { onTapped: root.openSettings("updates") }
        }

        Item {
          visible: Config.s.barBell
          Layout.preferredWidth: bellRow.implicitWidth
          Layout.preferredHeight: bellRow.implicitHeight
          Layout.alignment: Qt.AlignVCenter

          RowLayout {
            id: bellRow
            anchors.fill: parent
            spacing: 3 * Config.paddingScale

            Text {
              text: "\uf0f3"
              color: bellHover.hovered ? Theme.accent : Theme.fg4
              font { family: Theme.nerdFontFamily; pixelSize: Theme.fontXs * Config.s.pillScale }
              Behavior on color { ColorAnimation { duration: Theme.motionBase } }
            }

            Text {
              visible: notificationModule.notifications.length > 0
              text: notificationModule.notifications.length
              color: Theme.fg
              font { family: Theme.fontFamily; pixelSize: Theme.fontXs * Config.s.pillScale; weight: 600 }
            }
          }

          HoverHandler { id: bellHover }
          MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: root.toggle("controlCenter")
          }
        }

        Item {
          visible: Recorder.active
          Layout.preferredWidth: 7
          Layout.preferredHeight: 12
          Layout.alignment: Qt.AlignVCenter

          Rectangle {
            anchors.centerIn: parent
            anchors.verticalCenterOffset: -0.5
            width: 7
            height: 7
            radius: Theme.radiusXs
            color: "#ff453a"  // recording dot: the one deliberate hardcoded colour (AGENTS.md)

            SequentialAnimation on opacity {
              running: Recorder.active && !Theme.still
              loops: Animation.Infinite
              OpacityAnimator { to: 0.35; duration: Theme.motionBlink; easing.type: Theme.easeInOut }
              OpacityAnimator { to: 1.0; duration: Theme.motionBlink; easing.type: Theme.easeInOut }
            }
          }
        }

      }

      Volume {
        id: volumeModule
        onVolumeChanged: box.showOsd("volume")
      }

      OsdBar {
          active: box.activeOsd === "volume" && !box.polkitOpen
          icon: volumeModule.icon
          iconColor: volumeModule.muted ? Theme.deleting : Theme.fg
          percent: volumeModule.vol / 100
          dimmed: volumeModule.muted
          valueText: volumeModule.muted ? "muted" : volumeModule.vol + "%"
      }

      OsdBar {
          active: box.activeOsd === "brightness" && !box.polkitOpen
          icon: BrightnessController.icon
          percent: BrightnessController.percent
          valueText: Math.round(BrightnessController.percent * 100) + "%"
      }

      OsdBar {
        active: box.activeOsd === "battery" && !box.polkitOpen
        icon: box.batteryIcon
        iconColor: box.batteryIconColor
        valueText: box.charging ? "Charging" : "Charging stopped"
        hasBar: false
      }

      NotificationPopup {
        id: islandPopup
        anchors { top: parent.top; topMargin: compact ? 0 : 12; horizontalCenter: parent.horizontalCenter }
        width: (compact ? box.baseWidth : Config.s.notificationWidth) - 28
        height: compact ? box.barHeight : implicitHeight
        compact: !box.popupHovered && !notif?.critical
        active: notificationModule.active
                && box.activeOsd === ""
                && !box.polkitOpen
        // the last one stays in it while it fades out
        Binding on notif {
          when: notificationModule.current !== null
          value: notificationModule.current
          restoreMode: Binding.RestoreNone
        }
        onDismissRequested: notificationModule.dismiss(notif._id)
      }

      OverlaySlot {
        id: cliphistSlot
        open: box.panel === "cliphist"
        openHeight: box.baseHeight - 26
        widthInset: 26
        sourceComponent: Cliphist { onCloseRequested: root.closeOverlays() }
      }

      OverlaySlot {
        id: wallpaperSlot
        open: box.panel === "wallpaperSwitcher"
        openHeight: 280
        sourceComponent: WallpaperSwitcher { onCloseRequested: root.closeOverlays() }
      }

      OverlaySlot {
        id: polkitSlot
        open: box.polkitOpen
        onTop: true
        openHeight: item ? item.implicitHeight : 0
        sourceComponent: PolkitPrompt { flow: polkitAgent.flow }
      }

      OverlaySlot {
        id: powerSlot
        open: box.panel === "powerMenu"
        openHeight: 70
        sourceComponent: PowerMenu { onCloseRequested: root.closeOverlays() }
      }

      OverlaySlot {
        id: recordSlot
        open: box.panel === "recordMenu"
        openHeight: 70
        sourceComponent: RecordMenu { output: root.focusedOutput; onCloseRequested: root.closeOverlays() }
      }

      OverlaySlot {
        id: appLauncherSlot
        open: box.panel === "appLauncher"
        openHeight: 386
        widthInset: 24
        sourceComponent: AppLauncher {
          onCloseRequested: root.closeOverlays()
          onSettingsRequested: page => root.openSettings(page)
        }
      }

      OverlaySlot {
        id: keybindSlot
        open: box.panel === "keybinds"
        openHeight: box.baseHeight - 40
        widthInset: 24
        sourceComponent: KeybindViewer { onCloseRequested: root.closeOverlays() }
      }

      Item {
        id: controlCenterPanel
        anchors.fill: parent
        readonly property bool open: box.panel === "controlCenter"
        onOpenChanged: if (open) forceActiveFocus()
        opacity: open && box.activeOsd === "" && !notificationModule.active && !box.polkitOpen ? 1 : 0
        visible: opacity > 0

        Behavior on opacity {
          NumberAnimation { duration: Theme.motionFast; easing.type: Theme.easeOut }
        }

        ColumnLayout {
          id: ccColumn
          anchors.left: parent.left
          anchors.right: parent.right
          anchors.top: parent.top
          anchors.margins: 10
          spacing: 6
          opacity: controlCenterPanel.open ? 1 : 0
          Behavior on opacity { LateFade {} }

          MediaPlayer { Layout.fillWidth: true }

          CcButtons {
            id: ccButtons
            Layout.fillWidth: true
            onSettingsRequested: page => root.openSettings(page)
          }

          Rectangle {
            Layout.fillWidth: true
            implicitHeight: sliderCol.implicitHeight + 16
            radius: Theme.radiusLg
            color: Theme.cardBg
            border.width: 1
            border.color: Theme.cardBorder

            ColumnLayout {
              id: sliderCol
              anchors.fill: parent
              anchors.leftMargin: 12
              anchors.rightMargin: 12
              anchors.topMargin: 8
              anchors.bottomMargin: 8
              spacing: 8

              SliderRow {
                icon: volumeModule.icon
                iconColor: volumeModule.muted ? Theme.deleting : Theme.fg
                fraction: Math.min(1, volumeModule.vol / Config.s.volumeMax)
                valueText: volumeModule.muted ? "muted" : volumeModule.vol + "%"
                onMoved: at => volumeModule.set(at * Config.s.volumeMax / 100)
              }

              SliderRow {
                icon: BrightnessController.icon
                fraction: BrightnessController.percent
                valueText: Math.round(BrightnessController.percent * 100) + "%"
                onMoved: at => BrightnessController.setPercent(at)
              }
            }
          }

          TrayModule {
            parentWindow: panelWindow
            Layout.fillWidth: true
            onSettingsRequested: page => root.openSettings(page)
          }

          NotificationHistory { Layout.fillWidth: true; source: notificationModule; shown: controlCenterPanel.open }
        }
      }

      Item {
        id: miniDashboardPanel
        anchors.fill: parent
        readonly property bool open: box.panel === "miniDashboard"
        onOpenChanged: {
          if (open) forceActiveFocus()
          else { calendarPopup.shown = false; weatherPopup.shown = false }
        }
        Binding {
          target: SystemMonitor
          property: "telemetryActive"
          value: miniDashboardPanel.open
        }
        opacity: open && box.activeOsd === "" && !notificationModule.active && !box.polkitOpen ? 1 : 0
        visible: opacity > 0

        Behavior on opacity {
          NumberAnimation { duration: Theme.motionFast; easing.type: Theme.easeOut }
        }

        ColumnLayout {
          anchors.fill: parent
          anchors.margins: 10
          spacing: 8
          opacity: miniDashboardPanel.open ? 1 : 0
          Behavior on opacity { LateFade {} }

          RowLayout {
            Layout.fillWidth: true
            spacing: 10

            ClippingRectangle {
              id: avatarClip
              Layout.preferredWidth: 34
              Layout.preferredHeight: 34
              radius: Theme.radiusMd
              property string imgPath: Config.s.displayPicture ? WallpaperController.fileUrl(Config.s.displayPicture) : ""
              color: (imgPath === "" || avatarImg.status !== Image.Ready) ? Theme.cardBg : "transparent"
              border.width: 1
              border.color: Theme.cardBorder

              Image {
                id: avatarImg
                anchors.fill: parent
                source: avatarClip.imgPath
                fillMode: Image.PreserveAspectCrop
                mipmap: true
                sourceSize: Qt.size(34, 34)
              }
            }

            ColumnLayout {
              spacing: 3
              Layout.alignment: Qt.AlignVCenter

              RowLayout {
                spacing: 6
                Text {
                  text: SystemMonitor.username
                  color: Theme.fg
                  font { family: Theme.fontFamily; pixelSize: Theme.fontMd; weight: 700 }
                }

                Rectangle {
                  radius: Theme.radiusSm
                  color: Theme.chipBg
                  border.width: 1
                  border.color: Theme.chipBorder
                  implicitHeight: 16
                  implicitWidth: hostText.implicitWidth + 8
                  Layout.alignment: Qt.AlignVCenter

                  Text {
                    id: hostText
                    anchors.centerIn: parent
                    text: "@" + SystemMonitor.hostname
                    color: Theme.accent
                    font { family: Theme.fontFamily; pixelSize: Theme.fontXs; weight: 600 }
                  }
                }
              }

              RowLayout {
                spacing: 4
                Text {
                  text: "\uf017"
                  color: Theme.fg5
                  font { family: Theme.nerdFontFamily; pixelSize: Theme.fontXs }
                }
                Text {
                  text: "up " + SystemMonitor.uptime
                  color: Theme.fg4
                  font { family: Theme.fontFamily; pixelSize: Theme.fontXs; weight: 400 }
                }
              }
            }

            Item { Layout.fillWidth: true }

            Battery {
              fontSize: Theme.fontXs
              Layout.alignment: Qt.AlignVCenter
            }
          }

          RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.minimumHeight: 64
            spacing: 8

            Rectangle {
              // IP + interface + the two rate rows need ~185px; the gauge card
              // takes whatever is left over.
              Layout.preferredWidth: 240
              Layout.fillHeight: true
              radius: Theme.radiusLg
              color: Theme.cardBg
              border.width: 1
              border.color: Theme.cardBorder

              RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 12
                anchors.rightMargin: 12
                spacing: 8

                IpStatus {
                  Layout.alignment: Qt.AlignVCenter
                }

                Item { Layout.fillWidth: true }

                Bandwidth {
                  Layout.alignment: Qt.AlignVCenter
                }
              }
            }

            ResourceGauge {
              Layout.fillWidth: true
              Layout.fillHeight: true
            }
          }

          Rectangle {
            Layout.fillWidth: true
            implicitHeight: 34
            radius: Theme.radiusLg
            color: Theme.cardBg
            border.width: 1
            border.color: Theme.cardBorder

            RowLayout {
              anchors.fill: parent
              anchors.leftMargin: 12
              anchors.rightMargin: 12
              spacing: 8

              Datetime {
                Layout.alignment: Qt.AlignVCenter
                onToggleCalendar: calendarIpc.toggle()
              }

              Item { Layout.fillWidth: true }

              WeatherIndicator {
                Layout.alignment: Qt.AlignVCenter
                onToggleWeather: weatherIpc.toggle()
              }
            }
          }
        }
      }
      SystemClock {
        id: clock
        precision: Config.s.clockFormat.includes("s") ? SystemClock.Seconds : SystemClock.Minutes
      }
    }

    }

  CalendarBox {
    id: calendarPopup
    screen: panelWindow.screen
    anchorY: Config.s.pillTopMargin + Math.round(box.height * box.dpi) + 5 * Config.s.dpiScale
  }

  WeatherPopup {
    id: weatherPopup
    screen: panelWindow.screen
    anchorY: Config.s.pillTopMargin + Math.round(box.height * box.dpi) + 5 * Config.s.dpiScale
  }

  NotificationServer {
    keepOnReload: false
    imageSupported: true
    actionsSupported: true
    actionIconsSupported: true
    bodySupported: true
    // bodies are rendered as escaped text plus http(s) links: see markup.js
    bodyMarkupSupported: false
    bodyHyperlinksSupported: true
    bodyImagesSupported: false
    persistenceSupported: true
    onNotification: notif => {
      notif.tracked = true
      notificationModule.enqueue(notif)
    }
  }

  NotificationModule { id: notificationModule; visible: false; overlayOpen: panelWindow.overlayActive; held: box.popupHovered }
  LazyLoader {
    active: !notificationModule.onIsland && !LockController.locked
    NotificationCorner { screen: root.barScreen; source: notificationModule; dpi: box.dpi }
  }

  // for other programs: it ends when the lock hides the window, so the monitors below look at KeepAwake themselves
  IdleInhibitor { window: panelWindow; enabled: KeepAwake.on }

  IdleMonitor {
    // Config.setIdleTimer keeps these ordered; the clamps also protect a
    // hand-edited config from dimming or sleeping in the wrong order.
    timeout: Math.max(30, Math.min(Config.s.idleDimSeconds, Config.s.idleLockSeconds - 1))
    enabled: !KeepAwake.on
    respectInhibitors: true
    onIsIdleChanged: {
      if (isIdle) BrightnessController.dim()
      else BrightnessController.restore()
    }
  }

  IdleMonitor {
    timeout: Math.max(60, Config.s.idleLockSeconds)
    enabled: !KeepAwake.on
    respectInhibitors: true
    onIsIdleChanged: {
      if (isIdle) LockController.lock()
    }
  }

  IdleMonitor {
    timeout: Math.max(Config.s.idleLockSeconds + 1, Config.s.idleScreenOffSeconds)
    enabled: !KeepAwake.on
    respectInhibitors: true
    onIsIdleChanged: {
      if (isIdle) {
        NiriController.powerOffMonitors()
      } else {
        NiriController.powerOnMonitors()
        BrightnessController.restore()
      }
    }
  }

  IdleMonitor {
    timeout: Math.max(Config.s.idleScreenOffSeconds + 1, Config.s.idleSuspendSeconds)
    enabled: !KeepAwake.on && Config.s.idleSuspendSeconds > 0
    // a playing video holds an idle inhibitor; it must keep the laptop awake too
    respectInhibitors: true
    onIsIdleChanged: {
      if (isIdle) NiriController.suspend()
    }
  }

  Variants {
    model: Quickshell.screens
    Wallpaper {
      required property var modelData
      screen: modelData
    }
  }

  // niri draws the overview backdrop per output
  Variants {
    model: Quickshell.screens
    Backdrop {
      required property var modelData
      screen: modelData
    }
  }

  LockScreen { notificationCount: notificationModule.notifications.length }

  // The session polkit agent; its prompt lives in the island (polkitSlot).
  PolkitAgent { id: polkitAgent }

}
