import QtQuick
import QtQuick.Layouts
import Quickshell.Io
import Quickshell.Services.Pipewire
import IslandBackend

// dwm-titus style settings list: sectioned rows with switches and action rows,
// plus wifi / bluetooth / audio / default-apps sub-pages. Hosted by shell.qml's
// OverlaySlot.
Rectangle {
  id: panel

  property bool shown: false
  property string diagnosticVerdict: ""
  property string page: "main"

  signal closeRequested
  signal pageRequested(string name)

  signal openWallpaperSwitcher
  signal openKeybinds
  signal openClipboard
  signal diagnosticsRequested
  signal openConfigFile

  anchors.fill: parent
  color: Theme.bg
  radius: Theme.radiusPanel
  visible: opacity > 0
  opacity: shown ? 1 : 0
  focus: true

  // The panel owns its whole surface. Declared first so it sits under every
  // interactive child; without it a left-click on a section header, a margin or
  // the 2 px gap between two rows falls through to box's MouseArea in shell.qml,
  // which closes the overlay.
  MouseArea { anchors.fill: parent }

  WiredVpnModel { id: wired }
  AudioModel { id: audioModel }
  DefaultAppsModel { id: appsModel }

  onVisibleChanged: {
    if (visible) { wired.refreshNetwork(); return }
    WifiController.stopScan()
    BluetoothController.stopScan()
  }

  // password entry for a secured, unsaved wifi network
  property bool passwordVisible: false
  property string passwordSsid: ""
  // the ssid of the attempt in flight, so success can dismiss the overlay
  property string pendingSsid: ""
  property bool showPassword: false

  // why the pairing overlay refused the submitted secret
  property string pairingError: ""

  // rows above the list on a sub-page: back, plus the radio and scan rows on the
  // two network pages
  readonly property int subStaticRows: 3
  readonly property int listHeaderRows: (page === "wifi" || page === "bluetooth")
                                       ? subStaticRows : 1

  property int selectedIndex: firstPageRow()

  // Identity of the selected list row (wifi SSID / device address / node name /
  // mime type). The models reorder and shrink under the cursor — a rescan
  // re-sorts by signal, a forget shifts the rows up, turning the radio off
  // empties the list — so the row is tracked by name and selectedIndex is only
  // ever derived from it.
  property string selectedKey: ""

  readonly property int subRowCount: page === "nightlight" ? 5 : listHeaderRows + listCount()

  readonly property var lightSliders: [
    { key: "low", label: "Night colour", from: 2500, to: 5000, step: 100, unit: "K" },
    { key: "high", label: "Day colour", from: 5000, to: 7000, step: 100, unit: "K" },
    { key: "gamma", label: "Intensity", from: 0.8, to: 1.2, step: 0.05, unit: "" }
  ]

  function lightSliderValue(key: string): real {
    if (key === "low") return Config.nightLightLowTemperature
    if (key === "high") return Config.nightLightHighTemperature
    return Config.nightLightGamma
  }

  function setLightSliderValue(key: string, value: real): void {
    let spec = null
    for (let i = 0; i < panel.lightSliders.length; i++)
      if (panel.lightSliders[i].key === key) spec = panel.lightSliders[i]
    if (!spec) return
    let next = Math.max(spec.from, Math.min(spec.to, value))
    next = key === "gamma" ? Math.round(next * 20) / 20
                            : Math.round(next / spec.step) * spec.step
    if (key === "low")
      Config.setNightLight(next, Config.nightLightHighTemperature, Config.nightLightGamma)
    else if (key === "high")
      Config.setNightLight(Config.nightLightLowTemperature, next, Config.nightLightGamma)
    else
      Config.setNightLight(Config.nightLightLowTemperature, Config.nightLightHighTemperature, next)
  }

  function adjustLightSlider(key: string, direction: int): void {
    const step = key === "gamma" ? 0.05 : 100
    panel.setLightSliderValue(key, panel.lightSliderValue(key) + direction * step)
  }

  readonly property var notificationDisplayPresets: [2000, 3000, 5000, 8000, 10000]
  readonly property var notificationHistoryPresets: [10, 20, 30, 50]
  readonly property var notificationOsdPresets: [500, 800, 1200, 1600]
  readonly property var idlePresets: ({
    dim: [60, 120, 300, 600, 900, 1800],
    lock: [120, 300, 330, 600, 900, 1800, 3600],
    off: [180, 360, 600, 900, 1800, 3600],
    suspend: [0, 300, 600, 900, 1800, 3600, 7200]
  })

  function nextPreset(values, current): var {
    const index = values.indexOf(current)
    if (index >= 0) return values[(index + 1) % values.length]
    // Cascading idle limits can produce 630s, 690s, ... that are not presets.
    // Move to the next larger slot instead of wrapping down to the first one.
    for (let i = 0; i < values.length; i++)
      if (values[i] > current) return values[i]
    return values[0]
  }

  function formatIdle(seconds: int): string {
    if (seconds <= 0) return "Never"
    return seconds % 60 === 0 ? (seconds / 60) + "m"
                              : (seconds / 60).toFixed(1) + "m"
  }

  function cycleNotificationDisplay(): void {
    Config.setNotificationPolicy(
      panel.nextPreset(panel.notificationDisplayPresets, Config.notificationDisplayTime),
      Config.maxNotificationsInStack, Config.avoidDuplicateNotifications, Config.osdDuration)
  }

  function cycleNotificationHistory(): void {
    Config.setNotificationPolicy(
      Config.notificationDisplayTime,
      panel.nextPreset(panel.notificationHistoryPresets, Config.maxNotificationsInStack),
      Config.avoidDuplicateNotifications, Config.osdDuration)
  }

  function cycleNotificationOsd(): void {
    Config.setNotificationPolicy(
      Config.notificationDisplayTime, Config.maxNotificationsInStack,
      Config.avoidDuplicateNotifications,
      panel.nextPreset(panel.notificationOsdPresets, Config.osdDuration))
  }

  function toggleNotificationDuplicates(): void {
    Config.setNotificationPolicy(Config.notificationDisplayTime,
      Config.maxNotificationsInStack, !Config.avoidDuplicateNotifications, Config.osdDuration)
  }

  function cycleIdle(key: string): void {
    const current = key === "dim" ? Config.idleDimSeconds
                  : key === "lock" ? Config.idleLockSeconds
                  : key === "off" ? Config.idleScreenOffSeconds
                  : Config.idleSuspendSeconds
    const list = key === "dim" ? panel.idlePresets.dim
               : key === "lock" ? panel.idlePresets.lock
               : key === "off" ? panel.idlePresets.off
               : panel.idlePresets.suspend
    Config.setIdleTimer(key, panel.nextPreset(list, current))
  }

  function nudgeSelected(direction: int): void {
    if (panel.page === "nightlight") {
      if (panel.selectedIndex === 1) {
        NightLightController.enabled = !NightLightController.enabled
        return
      }
      if (panel.selectedIndex >= 2) {
        const slider = panel.lightSliders[panel.selectedIndex - 2]
        if (slider) panel.adjustLightSlider(slider.key, direction)
      }
      return
    }
    if (panel.page === "streams") {
      audioModel.adjustStreamVolume(panel.selectedStreamNode(), direction)
      return
    }
    if (panel.page === "main") {
      const row = panel.rows[panel.selectedIndex]
      if (row && row.cycle && !row.toggle) { row.cycle(); return }
    }
    panel.toggleSelected()
  }

  function firstSelectable(): int {
    for (let i = 0; i < rows.length; i++)
      if (rows[i].section === undefined) return i
    return 0
  }

  function firstPageRow(): int {
    return page === "main" ? firstSelectable() : 0
  }

  function isSelectable(i: int): bool {
    return i >= 0 && i < rows.length && rows[i].section === undefined
  }

  function pageRowCount(): int {
    return page === "main" ? rows.length : subRowCount
  }

  // the audio pages share one page, so they share its repeater and body;
  // nothing reads these on the main page
  readonly property var listRepeater: page === "wifi" ? wifiPage.repeater
                                    : page === "bluetooth" ? btPage.repeater
                                    : page === "apps" ? appsPage.repeater
                                    : page === "streams" ? streamsPage.repeater
                                    : audioPage.repeater

  // the scrolling body that holds listRepeater's rows
  readonly property var listView: page === "wifi" ? wifiPage.list
                                : page === "bluetooth" ? btPage.list
                                : page === "apps" ? appsPage.list
                                : page === "streams" ? streamsPage.list
                                : audioPage.list

  function listCount(): int {
    return page === "main" || page === "nightlight" ? 0 : listRepeater.count
  }

  function listKeyAt(listIndex: int): string {
    if (listIndex < 0) return ""
    const item = listRepeater.itemAt(listIndex)
    return item && item.rowKey !== undefined ? item.rowKey : ""
  }

  function listIndexOfKey(key: string): int {
    if (key.length === 0) return -1
    for (let i = 0; i < listCount(); i++)
      if (listKeyAt(i) === key) return i
    return -1
  }

  // Single entry point for the selection, so selectedIndex and selectedKey can
  // never point at different rows.
  function selectRow(index: int): void {
    panel.selectedIndex = index
    panel.selectedKey = panel.page === "main" || panel.page === "nightlight"
                     || index < panel.listHeaderRows
                     ? "" : panel.listKeyAt(index - panel.listHeaderRows)
  }

  // After the model reorders or shrinks: keep the same row selected by name, or
  // fall back to the first list row when it is gone (first static row if empty).
  function rebindSelection(): void {
    if (panel.page === "main" || panel.page === "nightlight"
        || panel.selectedIndex < panel.listHeaderRows) return
    const found = panel.listIndexOfKey(panel.selectedKey)
    if (found >= 0) { panel.selectedIndex = panel.listHeaderRows + found; return }
    panel.selectRow(panel.listCount() > 0 ? panel.listHeaderRows : 0)
  }

  function moveSelection(step: int): void {
    const count = pageRowCount()
    if (count <= 0) return
    let i = panel.selectedIndex
    for (let n = 0; n < count; n++) {
      i = (i + step + count) % count
      if (page === "main" ? isSelectable(i) : true) {
        panel.selectRow(i)
        if (panel.page === "main") panel.ensureRowVisible(i)
        else if (panel.page !== "nightlight" && i >= panel.listHeaderRows)
          panel.ensureListVisible(i - panel.listHeaderRows)
        return
      }
    }
  }

  function ensureListVisible(listIndex: int): void {
    const list = panel.listView
    if (!list || list.height <= 0) return
    const top = listIndex * 34
    if (top < list.contentY) list.contentY = top
    else if (top + 32 > list.contentY + list.height) list.contentY = top + 32 - list.height
  }

  // the main page scrolls too: it has more sections than the panel is tall
  function ensureRowVisible(index: int): void {
    const row = mainRows.itemAt(index)
    if (!row || mainList.height <= 0) return
    if (row.y < mainList.contentY) mainList.contentY = row.y
    else if (row.y + row.height > mainList.contentY + mainList.height)
      mainList.contentY = row.y + row.height - mainList.height
  }

  function activateSelected(): void {
    if (panel.passwordVisible) { panel.submitPassword(); return }
    if (panel.page === "bluetooth" && BluetoothPairingAgent.requestActive) { panel.submitPairing(); return }
    if (panel.page === "nightlight") {
      if (panel.selectedIndex === 0) panel.pageRequested("main")
      else if (panel.selectedIndex === 1)
        NightLightController.enabled = !NightLightController.enabled
      return
    }
    if (panel.page === "main") {
      const row = rows[panel.selectedIndex]
      if (!row || !isSelectable(panel.selectedIndex)) return
      if (row.activate) row.activate()
      else if (row.toggle) row.toggle()
      else if (row.cycle) row.cycle()
      return
    }
    if (panel.selectedIndex === 0) { panel.pageRequested("main"); return }
    if (panel.listHeaderRows === panel.subStaticRows) { // wifi / bluetooth
      if (panel.selectedIndex === 1) { panel.toggleSelected(); return }
      if (panel.selectedIndex === 2) { panel.scanSelected(); return }
    }
    // Act on the row selectedKey names, never on whatever now sits at selectedIndex.
    let i = panel.listIndexOfKey(panel.selectedKey)
    if (i < 0) { panel.rebindSelection(); i = panel.listIndexOfKey(panel.selectedKey) }
    if (i < 0) return
    const item = panel.listRepeater.itemAt(i)
    if (item && item.activate) item.activate()
  }

  function toggleSelected(): void {
    if (panel.page === "main") {
      const row = rows[panel.selectedIndex]
      if (row && row.toggle) row.toggle()
    } else if (panel.selectedIndex === 1 && panel.listHeaderRows === panel.subStaticRows) {
      if (panel.page === "wifi") WifiController.setEnabled(!WifiController.enabled)
      else if (panel.page === "bluetooth") BluetoothController.setEnabled(!BluetoothController.enabled)
    }
  }

  function scanSelected(): void {
    if (panel.page === "wifi") {
      if (WifiController.enabled) WifiController.scan()
    } else if (panel.page === "bluetooth") {
      if (BluetoothController.enabled) BluetoothController.refreshDevices(true)
    }
  }

  function selectedStreamNode(): var {
    const index = panel.listIndexOfKey(panel.selectedKey)
    return index >= 0 ? audioModel.streamNodes[index] : null
  }

  function pageTitle(): string {
    if (panel.page === "nightlight") return "Night light"
    if (panel.page === "audioout") return "Output devices"
    if (panel.page === "audioin") return "Input devices"
    if (panel.page === "streams") return "Application streams"
    if (panel.page === "apps") return "Default apps"
    return ""
  }

  function handleEscape(): void {
    if (panel.passwordVisible) { panel.cancelPassword(); return }
    if (panel.page === "bluetooth" && BluetoothPairingAgent.requestActive) { panel.cancelPairing(); return }
    if (panel.page !== "main") { panel.pageRequested("main"); return }
    panel.closeRequested()
  }

  function startPassword(ssid: string): void {
    panel.passwordSsid = ssid
    panel.showPassword = false
    panel.passwordVisible = true
    Qt.callLater(panel.focusPassword)
  }

  // The overlay stays up for the whole attempt: it is dismissed on success (the
  // requested ssid comes up connected) or by the user, and a wrong password
  // leaves the field in place with the backend's error next to it.
  function submitPassword(): void {
    if (!panel.passwordVisible || panel.passwordSsid.length === 0) return
    if (!WifiController.enabled || WifiController.busy) return
    WifiController.clearMessages()
    panel.pendingSsid = panel.passwordSsid
    WifiController.connectTo(WifiController.networks.find(n => n.name === panel.passwordSsid) ?? null, passwordOverlay.field.text)
  }

  function cancelPassword(): void {
    panel.passwordVisible = false
    panel.passwordSsid = ""
    panel.pendingSsid = ""
    passwordOverlay.field.text = ""
    panel.forceActiveFocus()
  }

  function submitPairing(): void {
    if (!BluetoothPairingAgent.requestActive) return

    if (BluetoothPairingAgent.requestRequiresInput) {
      const secret = btPairOverlay.field.text.trim()
      // submitSecret() silently refuses empty or out-of-range input; validate
      // here so the overlay never stays up around a field that goes nowhere.
      if (secret.length === 0) {
        panel.pairingError = BluetoothPairingAgent.requestNumericInput
              ? "Enter the passkey shown on the device" : "Enter the PIN"
        btPairOverlay.field.forceActiveFocus()
        return
      }
      if (BluetoothPairingAgent.requestNumericInput && !/^\d{1,6}$/.test(secret)) {
        panel.pairingError = "A passkey is 1–6 digits"
        btPairOverlay.field.forceActiveFocus()
        return
      }
      BluetoothPairingAgent.submitSecret(secret)
      if (BluetoothPairingAgent.requestActive) {
        panel.pairingError = "A passkey is 1–6 digits"
        btPairOverlay.field.forceActiveFocus()
        return
      }
      btPairOverlay.field.text = ""
      panel.pairingError = ""
    } else if (BluetoothPairingAgent.requestRequiresConfirmation) {
      BluetoothPairingAgent.confirmRequest()
    } else {
      BluetoothPairingAgent.cancelRequest()
    }
    panel.forceActiveFocus()
  }

  function cancelPairing(): void {
    if (!BluetoothPairingAgent.requestActive) return
    if (BluetoothPairingAgent.requestRequiresConfirmation) BluetoothPairingAgent.rejectRequest()
    else BluetoothPairingAgent.cancelRequest()
    btPairOverlay.field.text = ""
    panel.forceActiveFocus()
  }

  Keys.onUpPressed: panel.moveSelection(-1)
  Keys.onDownPressed: panel.moveSelection(1)
  Keys.onReturnPressed: panel.activateSelected()
  Keys.onEnterPressed: panel.activateSelected()
  Keys.onSpacePressed: panel.activateSelected()
  Keys.onLeftPressed: panel.nudgeSelected(-1)
  Keys.onRightPressed: panel.nudgeSelected(1)
  Keys.onEscapePressed: panel.handleEscape()

  onPageChanged: {
    panel.selectRow(panel.firstPageRow())
    panel.passwordVisible = false
    panel.passwordSsid = ""
    panel.pendingSsid = ""
    panel.pairingError = ""
    if (panel.page === "main" || panel.page === "wifi") wired.refreshNetwork()
    if (panel.page !== "wifi") WifiController.stopScan()
    if (panel.page !== "bluetooth") BluetoothController.stopScan()
    if (panel.page === "wifi" && WifiController.enabled) WifiController.scan()
    else if (panel.page === "bluetooth" && BluetoothController.enabled) BluetoothController.refreshDevices(true)
    else if (panel.page === "apps") appsModel.refreshApps()
    panel.forceActiveFocus()
  }

  Component.onCompleted: {
    wired.refreshNetwork()
    if (panel.page === "wifi" && WifiController.enabled) WifiController.scan()
    else if (panel.page === "bluetooth" && BluetoothController.enabled) BluetoothController.refreshDevices(true)
    else if (panel.page === "apps") appsModel.refreshApps()
  }

  // the host unloads the panel on close, which can come before visible changes
  Component.onDestruction: WifiController.stopScan()

  // Both models reset wholesale (a rescan re-sorts by signal, a device drops out,
  // the radio goes off) and the Repeaters rebuild their delegates; re-resolve the
  // selection once that has settled.
  Connections {
    target: WifiController
    function onNetworksChanged() { Qt.callLater(panel.rebindSelection) }
  }

  Connections {
    target: BluetoothController.devices
    function onModelReset() { Qt.callLater(panel.rebindSelection) }
  }

  // A password attempt ends either connected — dismiss the overlay — or with the
  // backend's error, which keeps it up with the field ready for another try.
  Connections {
    target: WifiController

    function onEnabledChanged() {
      if (panel.page === "wifi") WifiController.scan()
    }

    function onCurrentSsidChanged() {
      if (panel.passwordVisible && panel.pendingSsid.length > 0
          && WifiController.currentSsid === panel.pendingSsid)
        panel.cancelPassword()
    }

    function onBusyChanged() {
      if (!panel.passwordVisible || WifiController.busy) return
      if (WifiController.currentSsid === panel.pendingSsid) return
      if (WifiController.errorMessage.length > 0) passwordOverlay.field.selectAll()
      Qt.callLater(panel.focusPassword)
    }
  }

  // Called through Qt.callLater: the field is not focusable until the overlay
  // that just turned visible (and the input's enabled binding) has settled.
  function focusPassword(): void {
    if (panel.passwordVisible) passwordOverlay.field.forceActiveFocus()
  }

  function focusBtSecret(): void {
    if (BluetoothPairingAgent.requestActive && BluetoothPairingAgent.requestRequiresInput)
      btPairOverlay.field.forceActiveFocus()
  }

  // value: live text for the right side, on: switch state, activate: row click,
  // toggle: switch click and Left/Right, cycle: click on the value text,
  // page: the name of the sub-page the row opens — that is what earns the chevron.
  readonly property var rows: [
    { section: "Network" },
    { icon: "\uf1eb", label: "Wi-fi",
      page: "wifi",
      value: () => WifiController.enabled
             ? (WifiController.currentSsid.length > 0 ? WifiController.currentSsid
                : (WifiController.statusText.length > 0 ? WifiController.statusText : "Disconnected"))
             : "Off",
      on: () => WifiController.enabled,
      activate: () => panel.pageRequested("wifi"),
      toggle: () => WifiController.setEnabled(!WifiController.enabled) },
    { icon: "\uf294", label: "Bluetooth",
      page: "bluetooth",
      value: () => BluetoothController.enabled
             ? (BluetoothController.currentDeviceName.length > 0 ? BluetoothController.currentDeviceName
                : (BluetoothController.statusText.length > 0 ? BluetoothController.statusText : "Disconnected"))
             : "Off",
      on: () => BluetoothController.enabled,
      activate: () => panel.pageRequested("bluetooth"),
      toggle: () => BluetoothController.setEnabled(!BluetoothController.enabled) },
    { icon: "\uf0e8", label: "Ethernet",
      value: () => wired.ethernetLabel(),
      on: () => wired.ethernetActive(),
      toggle: () => wired.toggleEthernet() },
    { icon: "\uf023", label: "VPN",
      value: () => wired.vpnLabel(),
      on: () => wired.activeVpn() !== null,
      toggle: () => wired.toggleVpn(),
      cycle: () => wired.cycleVpn() },

    { section: "Audio" },
    { icon: "\uf028", label: "Output device",
      page: "audioout",
      value: () => audioModel.defaultOutputLabel(),
      activate: () => panel.pageRequested("audioout") },
    { icon: "\uf130", label: "Input device",
      page: "audioin",
      value: () => audioModel.defaultInputLabel(),
      activate: () => panel.pageRequested("audioin") },
    { icon: "\uf001", label: "App streams",
      page: "streams",
      value: () => audioModel.streamNodes.length + " active",
      activate: () => panel.pageRequested("streams") },

    { section: "Display" },
    { icon: "\uf03e", label: "Wallpaper",
      value: () => {
        const path = WallpaperController.path
        return path.length > 0 ? path.split("/").pop() : "None"
      },
      activate: () => panel.openWallpaperSwitcher() },
    { icon: "\uf03e", label: "Fit mode",
      value: () => WallpaperController.mode,
      cycle: () => {
        const modes = WallpaperController.modes
        const i = modes.indexOf(WallpaperController.mode)
        WallpaperController.setMode(modes[(i + 1) % modes.length])
      } },
    { icon: "\uf008", label: "Slideshow",
      value: () => WallpaperController.slideshowEnabled
             ? WallpaperController.slideshowIntervalMinutes + "m" : "Off",
      on: () => WallpaperController.slideshowEnabled,
      toggle: () => WallpaperController.slideshowEnabled = !WallpaperController.slideshowEnabled,
      cycle: () => {
        const steps = [5, 15, 30, 60, 120]
        const i = steps.indexOf(WallpaperController.slideshowIntervalMinutes)
        WallpaperController.slideshowIntervalMinutes = steps[(i + 1) % steps.length]
      } },
    { icon: "\uf186", label: "Night light",
      page: "nightlight",
      value: () => !NightLightController.enabled ? "Off"
             : (NightLightController.active ? NightLightController.temperature + "K" : "Starting"),
      on: () => NightLightController.enabled,
      activate: () => panel.pageRequested("nightlight"),
      toggle: () => NightLightController.enabled = !NightLightController.enabled },

    { section: "Notifications" },
    { icon: "\uf1f6", label: "Quiet mode",
      value: () => Notifier.dndEnabled ? "On" : "Off",
      on: () => Notifier.dndEnabled,
      toggle: () => Notifier.dndEnabled = !Notifier.dndEnabled },
    { icon: "\uf0f3", label: "Toast duration",
      value: () => Math.round(Config.notificationDisplayTime / 1000) + "s",
      cycle: () => panel.cycleNotificationDisplay() },
    { icon: "\uf1da", label: "History depth",
      value: () => Config.maxNotificationsInStack + " items",
      cycle: () => panel.cycleNotificationHistory() },
    { icon: "\uf0c5", label: "Collapse repeats",
      value: () => Config.avoidDuplicateNotifications ? "On" : "Off",
      on: () => Config.avoidDuplicateNotifications,
      toggle: () => panel.toggleNotificationDuplicates() },
    { icon: "\uf017", label: "OSD duration",
      value: () => Config.osdDuration + "ms",
      cycle: () => panel.cycleNotificationOsd() },

    { section: "Power" },
    { icon: "\uf185", label: "Dim after",
      value: () => panel.formatIdle(Config.idleDimSeconds),
      cycle: () => panel.cycleIdle("dim") },
    { icon: "\uf023", label: "Lock after",
      value: () => panel.formatIdle(Config.idleLockSeconds),
      cycle: () => panel.cycleIdle("lock") },
    { icon: "\uf108", label: "Screen off after",
      value: () => panel.formatIdle(Config.idleScreenOffSeconds),
      cycle: () => panel.cycleIdle("off") },
    { icon: "\uf186", label: "Suspend after",
      value: () => panel.formatIdle(Config.idleSuspendSeconds),
      cycle: () => panel.cycleIdle("suspend") },

    { section: "Shell" },
    { icon: "\uf11c", label: "Keybinds",
      activate: () => panel.openKeybinds() },
    { icon: "\uf0ea", label: "Clipboard",
      activate: () => panel.openClipboard() },

    { section: "System" },
    { icon: "\uf085", label: "Default apps",
      page: "apps",
      activate: () => panel.pageRequested("apps") },
    { icon: "\uf0f1", label: "Diagnostics",
      value: () => panel.diagnosticVerdict.length > 0 ? panel.diagnosticVerdict : "Not run",
      activate: () => panel.diagnosticsRequested() },
    { icon: "\uf15c", label: "Config file",
      activate: () => panel.openConfigFile() }
  ]

  // ---------------------------------------------------------------- main page
  // Flickable, not a bare layout: there are more sections than fit in the panel,
  // and a squeezed ColumnLayout would crop the rows.
  Flickable {
    id: mainList

    anchors.fill: parent
    anchors.margins: 12
    clip: true
    boundsBehavior: Flickable.StopAtBounds
    contentHeight: mainPage.implicitHeight
    contentWidth: width
    visible: panel.page === "main"

    ColumnLayout {
      id: mainPage

      width: mainList.width
      spacing: 1

      Repeater {
        id: mainRows

        model: panel.rows

        delegate: Item {
          id: entry

          readonly property bool isSection: modelData.section !== undefined
          readonly property var row: modelData
          readonly property bool isSelected: !isSection && panel.selectedIndex === index
          readonly property bool hasSwitch: row.toggle !== undefined
          readonly property bool switchOn: row.on ? row.on() : false
          readonly property string rowValue: row.value ? row.value() : ""

          Layout.fillWidth: true
          Layout.preferredHeight: entry.isSection ? 12 : 32

          function select(): void {
            panel.selectRow(index)
          }

          function activate(): void {
            entry.select()
            if (entry.row.activate) entry.row.activate()
            else if (entry.row.toggle) entry.row.toggle()
            else if (entry.row.cycle) entry.row.cycle()
          }

          Text {
            visible: entry.isSection
            anchors.left: parent.left
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 1
            text: entry.isSection ? entry.row.section.toUpperCase() : ""
            color: Theme.fg4
            font { family: Theme.fontFamily; pixelSize: Theme.fontXs; weight: 600 }
            font.letterSpacing: 1.5
          }

          Rectangle {
            id: rowBox

            visible: !entry.isSection
            anchors.fill: parent
            radius: Theme.radiusLg
            color: entry.isSelected || rowHover.hovered ? Theme.bg5 : "transparent"
            border.width: entry.isSelected ? 1 : 0
            border.color: Theme.accent

            Behavior on color { ColorAnimation { duration: Theme.motionFast } }

            HoverHandler { id: rowHover }

            MouseArea {
              anchors.fill: parent
              cursorShape: Qt.PointingHandCursor
              onClicked: entry.activate()
            }

            RowLayout {
              anchors.fill: parent
              anchors.leftMargin: 10
              anchors.rightMargin: 10
              spacing: 8

              Text {
                text: entry.isSection || entry.row.icon === undefined ? "" : entry.row.icon
                color: entry.isSelected ? Theme.accent : Theme.fg4
                font { family: Theme.nerdFontFamily; pixelSize: Theme.fontMd }
              }

              Text {
                Layout.fillWidth: true
                text: entry.isSection || entry.row.label === undefined ? "" : entry.row.label
                color: Theme.fg
                font { family: Theme.fontFamily; pixelSize: Theme.fontXs; weight: entry.isSelected ? 600 : 500 }
                elide: Text.ElideRight
              }

              Item {
                id: valueBox

                visible: entry.row.value !== undefined
                Layout.preferredWidth: Math.min(valueText.implicitWidth, 150)
                Layout.preferredHeight: 16

                Text {
                  id: valueText

                  anchors.fill: parent
                  text: entry.rowValue
                  color: Theme.fg4
                  font { family: Theme.fontFamily; pixelSize: Theme.fontXs; weight: 400 }
                  horizontalAlignment: Text.AlignRight
                  verticalAlignment: Text.AlignVCenter
                  elide: Text.ElideRight
                }

                MouseArea {
                  anchors.fill: parent
                  enabled: entry.row.cycle !== undefined
                  cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                  onClicked: {
                    entry.select()
                    if (entry.row.cycle) entry.row.cycle()
                  }
                }
              }

              Item {
                id: switchBox

                visible: entry.hasSwitch
                Layout.preferredWidth: 28
                Layout.preferredHeight: 16

                Rectangle {
                  anchors.fill: parent
                  radius: Theme.radiusMd
                  color: entry.switchOn ? Theme.accent : Theme.chipBg

                  Behavior on color { ColorAnimation { duration: Theme.motionFast } }

                  Rectangle {
                    width: 12
                    height: 12
                    y: 2
                    x: entry.switchOn ? 14 : 2
                    radius: Theme.radiusSm
                    color: entry.switchOn ? Theme.bg : Theme.fg4

                    Behavior on x {
                      NumberAnimation { duration: Theme.motionFast; easing.type: Theme.easeOut }
                    }
                    Behavior on color { ColorAnimation { duration: Theme.motionFast } }
                  }
                }

                MouseArea {
                  anchors.fill: parent
                  cursorShape: Qt.PointingHandCursor
                  onClicked: {
                    entry.select()
                    if (entry.row.toggle) entry.row.toggle()
                  }
                }
              }

              Text {
                visible: entry.row.page !== undefined
                Layout.preferredWidth: 8
                text: "›"
                color: Theme.fg4
                horizontalAlignment: Text.AlignRight
                font { family: Theme.fontFamily; pixelSize: Theme.fontLg }
              }
            }
          }
        }
      }
    }
  }

  // -------------------------------------------------------------- sub-pages
  ColumnLayout {
    id: subPage
    anchors.fill: parent
    anchors.margins: 12
    spacing: 2
    visible: panel.page !== "main"

    Rectangle {
      id: backRow

      Layout.fillWidth: true
      Layout.preferredHeight: 32
      radius: Theme.radiusLg
      color: panel.selectedIndex === 0 || backHover.hovered ? Theme.bg5 : "transparent"
      border.width: panel.selectedIndex === 0 ? 1 : 0
      border.color: Theme.accent

      Behavior on color { ColorAnimation { duration: Theme.motionFast } }

      HoverHandler { id: backHover }

      MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: {
          panel.selectRow(0)
          panel.pageRequested("main")
        }
      }

      RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 10
        anchors.rightMargin: 10
        spacing: 8

        Text {
          text: "‹"
          color: panel.selectedIndex === 0 ? Theme.accent : Theme.fg4
          font { family: Theme.fontFamily; pixelSize: Theme.fontLg }
        }

        Text {
          Layout.fillWidth: true
          text: "Back"
          color: Theme.fg
          font { family: Theme.fontFamily; pixelSize: Theme.fontXs; weight: panel.selectedIndex === 0 ? 600 : 500 }
        }

        Text {
          visible: panel.pageTitle().length > 0
          text: panel.pageTitle()
          color: Theme.fg5
          font { family: Theme.fontFamily; pixelSize: Theme.fontXs }
        }
      }
    }

    Item {
      Layout.fillWidth: true
      Layout.fillHeight: true

      // ------------------------------------------------------ night light page
      SettingsNightLightPage { id: nightLightPage }

      // ----------------------------------------------------------- wifi page
      SettingsWifiPage { id: wifiPage }

      // ------------------------------------------------------ bluetooth page
      SettingsBluetoothPage { id: btPage }

      // ----------------------------------------------------------- audio page
      // Output and input share one page: only the model, the marker and the
      // writable property differ, and the list itself is identical.
      SettingsAudioPage { id: audioPage }

      // --------------------------------------------------- application streams
      SettingsStreamsPage { id: streamsPage }

      // ------------------------------------------------------ default apps page
      SettingsAppsPage { id: appsPage }
    }
  }

  // ------------------------------------------------------- wifi password
  SettingsWifiPasswordOverlay { id: passwordOverlay }

  // ------------------------------------------------- bluetooth pairing agent
  SettingsPairingOverlay { id: btPairOverlay }
}
