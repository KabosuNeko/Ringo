pragma Singleton
import QtQml
import Quickshell
import Quickshell.Io
import "jsonc.js" as Jsonc

Singleton {
  id: root

  // Plain QML values instead of JsonAdapter: the file is JSONC and the strict
  // JSON parser would discard every value as soon as a comment was added.
  QtObject {
    id: values

    property string displayPicture: Quickshell.env("HOME") + "/.pfp.png"
    property string clockFormat: "hh:mm"
    property int pillTopMargin: 9
    property int pillBottomMargin: 26
    property string textFontFamily: "Maple Mono NF"
    property string nerdFontFamily: "Maple Mono NF"
    property int notificationDisplayTime: 3000
    property int maxNotificationsInStack: 20
    property int osdDuration: 800
    property string weatherUnits: "metric"
    property string weatherLocation: "Ho Chi Minh City"
    property int weatherRefreshInterval: 3600000
    property bool avoidDuplicateNotifications: true
    property string defaultTerminal: "foot"
    property real pillScale: 1.0
    property real dpiScale: 1.4
    property string wallpapersDir: Quickshell.env("HOME") + "/Pictures/Wallpapers"
    property bool wsCloseOnWallpaperSet: true
    property bool wsAnimation: true
    property int nightLightLowTemperature: 4000
    property int nightLightHighTemperature: 6500
    property real nightLightGamma: 1.0
    // 0 = follow the weather location
    property real nightLightLatitude: 0
    property real nightLightLongitude: 0
    property int slideshowIntervalMinutes: 30
    property int idleDimSeconds: 300
    property int idleLockSeconds: 330
    property int idleScreenOffSeconds: 360
    property int idleSuspendSeconds: 600

    // read as Config.s.<key>; saved to config.jsonc once changed in Settings
    property string accentColor: "" // "" follows the wallpaper
    property string theme: "" // one of `wal --theme`; "" follows the wallpaper
    property string iconTheme: ""
    property real surfaceOpacity: 0.8
    property int textSize: 12
    property bool reduceMotion: false
    property string cursorTheme: "Bibata-Modern-Amber"
    property int cursorSize: 24
    property bool barDate: true
    property bool barWeather: true
    property bool barBatteryAlways: false
    property bool barBell: true
    property bool barUpdates: true
    property string launcherMode: "apps"
    property string searchUrl: "" // "" asks Firefox's own engine; else a page with %s
    property string notificationPosition: "island" // island, top-left, top-right, bottom-left or bottom-right
    property int notificationWidth: 320
    property int notificationCount: 3 // at once, in a corner; the island holds one
    property bool notificationSound: false
    property bool quietHours: false
    property string quietStart: "22:00"
    property string quietEnd: "07:00"
    property bool quietRecording: false
    property int volumeMax: 100
    property int lockBlur: 64
    property int lockDim: 60
    property bool lockClock: true
    property string lockMessage: ""
    property bool lockFingerprint: false
    property int batteryLow: 15
    property int batteryCritical: 5
    property string batteryAction: "none" // none, suspend or poweroff
    property string nightSchedule: "sun" // sun or hours
    property string nightStart: "19:00"
    property string nightEnd: "06:30"
    property string recordDir: "~/Videos"
    property string recordName: "recording_%Y%m%d_%H%M%S"
    property bool recordRegion: false
    property int recordFps: 60
    property string recordQuality: "5 MB"
    property bool recordCursor: true

    property int shotDelay: 0
    property string shotFormat: "png" // png or jpeg
    property bool shotPointer: true
    property bool shotCopy: true
    property bool shotNotify: true

    // niri's: written to its config by NiriSettings
    property string screenshotDir: "~/Pictures/Screenshots"
    property string screenshotName: "screenshot_%Y-%m-%d_%H-%M-%S"
    property int repeatDelay: 600
    property int repeatRate: 25
    property string kbLayout: "us"
    property string kbOptions: ""
    property bool numlock: true
    property bool focusFollowsMouse: true
    property real pointerSpeed: 0
    property bool pointerFlat: false
    property bool leftHanded: false
    property real touchpadSpeed: 0
    property bool naturalScroll: true
    property bool tapToClick: true
    property bool tapDrag: true
    property bool typingOff: false
    property bool clickFingers: false
    property bool edgeScroll: false
    property int gaps: 6
    property int borderWidth: 0
    property string borderColor: "accent" // accent or #rrggbb
    property bool shadows: true
    property bool blur: true
    property int cornerRadius: 8
    property real activeOpacity: 1
    property real inactiveOpacity: 0.9
    property string centerFocused: "never"
    property real columnWidth: 0.5
  }

  FileView {
    id: configFile
    path: Quickshell.env("HOME") + "/.config/ringo-shell/config.jsonc"
    watchChanges: true
    atomicWrites: true
    blockLoading: true
    // onLoaded fires once and can precede the text; textChanged covers the
    // initial read and every reload. Our own setText() also emits it, so skip
    // that one and let onSaved finish the write.
    onFileChanged: configFile.reload()
    onTextChanged: if (!root.configWriting) root.finishLoad()
    onLoaded: { root.missing = false; root.finishLoad() }
    onLoadFailed: error => root.missing = error === FileViewError.FileNotFound
    onSaved: { root.missing = false; root.finishLoad() }
    onSaveFailed: error => {
      root.configWriting = false
      root.pendingValues = root.mergeValues(root.writingValues, root.pendingValues)
      root.writingValues = ({})
      root.configError = "Could not save config: " + error
      console.warn(root.configError)
    }
  }

  // Writes are serialized: a second row edit made while the first save is in
  // flight is merged into the next write instead of reading stale file text.
  property var pendingValues: ({})
  property var writingValues: ({})
  property bool configWriting: false
  property string configError: ""
  property bool broken: false // not JSONC: never written to, the user is still fixing it
  property bool missing: false

  readonly property alias s: values
  // the keys config.jsonc itself holds: NiriSettings leaves the others to niri's own files
  property var saved: ({})

  readonly property alias displayPicture: values.displayPicture
  readonly property alias clockFormat: values.clockFormat
  readonly property alias pillTopMargin: values.pillTopMargin
  readonly property alias pillBottomMargin: values.pillBottomMargin
  readonly property alias textFontFamily: values.textFontFamily
  readonly property alias nerdFontFamily: values.nerdFontFamily
  readonly property alias notificationDisplayTime: values.notificationDisplayTime
  readonly property alias maxNotificationsInStack: values.maxNotificationsInStack
  readonly property alias osdDuration: values.osdDuration
  readonly property alias weatherUnits: values.weatherUnits
  readonly property alias weatherLocation: values.weatherLocation
  readonly property alias weatherRefreshInterval: values.weatherRefreshInterval
  readonly property alias avoidDuplicateNotifications: values.avoidDuplicateNotifications
  readonly property alias defaultTerminal: values.defaultTerminal
  readonly property alias pillScale: values.pillScale
  readonly property alias dpiScale: values.dpiScale
  readonly property real paddingScale: 1 + (pillScale - 1) * 0.6  // sub linear, keep padding sane
  readonly property alias wallpapersDir: values.wallpapersDir
  readonly property alias wsCloseOnWallpaperSet: values.wsCloseOnWallpaperSet
  readonly property alias wsAnimation: values.wsAnimation
  readonly property alias nightLightLowTemperature: values.nightLightLowTemperature
  readonly property alias nightLightHighTemperature: values.nightLightHighTemperature
  readonly property alias nightLightGamma: values.nightLightGamma
  readonly property alias nightLightLatitude: values.nightLightLatitude
  readonly property alias nightLightLongitude: values.nightLightLongitude
  readonly property alias slideshowIntervalMinutes: values.slideshowIntervalMinutes
  readonly property alias idleDimSeconds: values.idleDimSeconds
  readonly property alias idleLockSeconds: values.idleLockSeconds
  readonly property alias idleScreenOffSeconds: values.idleScreenOffSeconds
  readonly property alias idleSuspendSeconds: values.idleSuspendSeconds

  function mergeValues(first: var, second: var): var {
    const out = {}
    for (const key in first) out[key] = first[key]
    for (const key in second) out[key] = second[key]
    return out
  }

  // whole numbers only where the property holds one
  readonly property var realKeys: ["pillScale", "dpiScale", "nightLightGamma", "nightLightLatitude", "nightLightLongitude",
    "pointerSpeed", "touchpadSpeed", "activeOpacity", "inactiveOpacity", "columnWidth", "surfaceOpacity"]

  function applyConfigValue(key: string, value: var): void {
    if (key === "objectName" || !(key in values) || typeof value !== typeof values[key]) return
    if (typeof value === "number" && !isFinite(value)) return
    values[key] = typeof value === "number" && !realKeys.includes(key) ? Math.round(value) : value
  }

  // A whole settings file, from Settings > System. False when it is not one.
  function restore(text: string): bool {
    let data
    try { data = Jsonc.parse(text) } catch (e) { return false }
    if (data === null || typeof data !== "object" || Array.isArray(data) || !Object.keys(data).some(k => k in values)) return false
    settle.stop()
    pendingValues = ({})
    configFile.setText(text)
    return true
  }

  // One setting from the Settings window. A slider drag calls it many times a second: the file is written once it settles.
  function set(key: string, value: var): void {
    if (!(key in values)) { console.warn("no such setting:", key); return }
    applyConfigValue(key, value)
    pendingValues = mergeValues(pendingValues, { [key]: values[key] })
    saved = mergeValues(saved, { [key]: values[key] })
    settle.restart()
  }
  Timer { id: settle; interval: 300; onTriggered: root.flushConfig() }
  Component.onDestruction: if (settle.running) flushConfig()

  function finishLoad(): void {
    loadConfig()
    root.configWriting = false
    root.writingValues = ({})
    if (root.broken) return
    root.configError = ""
    if (Object.keys(root.pendingValues).length > 0 && !settle.running)
      flushConfig()
  }

  // what a setting goes back to once the file no longer holds it
  property var defaults: null
  function keepDefaults(): void {
    if (defaults) return
    defaults = {}
    for (const key in values)
      if (key !== "objectName" && typeof values[key] !== "function") defaults[key] = values[key]
  }
  Component.onCompleted: keepDefaults()

  function loadConfig(): void {
    keepDefaults()
    const raw = configFile.text()
    if (raw.length === 0) return
    let data
    try {
      data = Jsonc.parse(raw)
      if (data === null || typeof data !== "object" || Array.isArray(data)) throw new Error("not an object")
    } catch (error) {
      root.broken = true
      root.configError = "config.jsonc has a syntax error; the settings in it are not used and changes are not saved until it is fixed."
      console.warn(root.configError, error)
      return
    }
    root.broken = false
    // a change not written yet is newer than the file
    data = mergeValues(data, mergeValues(writingValues, pendingValues))
    for (const key in defaults) applyConfigValue(key, key in data ? data[key] : defaults[key])
    saved = data
  }

  function flushConfig(): bool {
    if (root.configWriting) return true
    if (root.broken) return false // the changes wait in pendingValues
    const text = root.missing ? "{\n}\n" : configFile.text()
    if (text.length === 0) return false // an editor may be halfway through a save
    const changes = root.pendingValues
    if (Object.keys(changes).length === 0) return true
    root.pendingValues = ({})
    root.writingValues = changes

    const next = Jsonc.edit(text, changes)
    if (next === null) {
      root.pendingValues = changes
      root.writingValues = ({})
      return false
    }
    root.configWriting = true
    configFile.setText(next)
    return true
  }

  function writeConfigKeys(changes: var): bool {
    for (const key in changes) values[key] = changes[key]
    root.pendingValues = root.mergeValues(root.pendingValues, changes)
    if (root.configWriting) return true
    return root.flushConfig()
  }

  function setNotificationPolicy(displayTime: int, maxStored: int,
                                 avoidDuplicate: bool, osdDuration: int): void {
    const display = Math.max(1000, Math.min(15000, Math.round(displayTime)))
    const stored = Math.max(1, Math.min(100, Math.round(maxStored)))
    const osd = Math.max(200, Math.min(5000, Math.round(osdDuration)))

    writeConfigKeys({
      notificationDisplayTime: display,
      maxNotificationsInStack: stored,
      avoidDuplicateNotifications: avoidDuplicate,
      osdDuration: osd
    })
  }

  // Keep dim < lock < screen-off < suspend, 30 s apart. Changing an earlier timer pushes
  // the later ones; changing a later one pulls the earlier ones back.
  function setIdleTimer(key: string, seconds: int): void {
    let dim = values.idleDimSeconds
    let lock = values.idleLockSeconds
    let off = values.idleScreenOffSeconds
    let suspend = values.idleSuspendSeconds

    if (key === "dim") {
      dim = Math.min(3600, seconds)
    } else if (key === "lock") {
      lock = Math.max(60, Math.min(7200, seconds))
      dim = Math.min(dim, lock - 30)
    } else if (key === "off") {
      off = Math.max(90, Math.min(21600, seconds))
      lock = Math.min(lock, off - 30)
      dim = Math.min(dim, lock - 30)
    } else if (key === "suspend") {
      suspend = Math.min(86400, seconds)
    } else return

    dim = Math.max(30, dim)
    lock = Math.max(dim + 30, lock)
    off = Math.max(lock + 30, off)
    suspend = suspend > 0 ? Math.max(off + 30, suspend) : 0 // 0: never

    writeConfigKeys({
      idleDimSeconds: dim,
      idleLockSeconds: lock,
      idleScreenOffSeconds: off,
      idleSuspendSeconds: suspend
    })
  }

  function setNightLight(low: int, high: int, gamma: real): void {
    const lo = Math.max(2000, Math.min(6500, Math.round(low)))
    const hi = Math.max(lo + 500, Math.min(10000, Math.round(high)))
    const g = Math.max(0.5, Math.min(1.5, gamma))

    writeConfigKeys({
      nightLightLowTemperature: lo,
      nightLightHighTemperature: hi,
      nightLightGamma: g
    })
  }
}
