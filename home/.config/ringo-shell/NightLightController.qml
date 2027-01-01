pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Runs wlsunset, which follows the sun at the weather's location.
Singleton {
  id: root

  property bool enabled: StateStore.get("nightlight.enabled", true) === true
  // manual override: "off", "high" or "low"
  property string force: normalized(StateStore.get("nightlight.force", "off"))

  property int temperature: 0 // what wlsunset last set; 0 = not running
  readonly property bool active: temperature > 0
  property string error: ""

  readonly property bool locationExplicit: Config.s.nightLightLatitude !== 0 || Config.s.nightLightLongitude !== 0
  readonly property real latitude: locationExplicit ? Config.s.nightLightLatitude : WeatherController.latitude
  readonly property real longitude: locationExplicit ? Config.s.nightLightLongitude : WeatherController.longitude

  // the weather has said where this is, or it does not matter; 0,0 is off the coast of Africa
  readonly property bool placed: Config.s.nightSchedule === "hours" || latitude !== 0 || longitude !== 0
  onPlacedChanged: Qt.callLater(root.restart)

  readonly property string args: ["-t", Config.s.nightLightLowTemperature, "-T", Config.s.nightLightHighTemperature,
    "-g", Config.s.nightLightGamma.toFixed(3), ...(Config.s.nightSchedule === "hours"
      ? ["-S", Config.s.nightEnd, "-s", Config.s.nightStart] : ["-l", latitude.toFixed(4), "-L", longitude.toFixed(4)])].join(" ")

  onArgsChanged: Qt.callLater(root.restart)
  onEnabledChanged: {
    // the default is not written back: that would loop through the binding above
    if (StateStore.get("nightlight.enabled", true) !== enabled) StateStore.set("nightlight.enabled", enabled)
    restart()
  }

  function normalized(force: string): string { return ["high", "low"].includes(force) ? force : "off" }

  function setForce(value: string): void {
    force = normalized(value)
    StateStore.set("nightlight.force", force)
    applyForce()
  }

  function start(): void { if (!engine.running) restart() }

  function restart(): void {
    error = ""
    retryTimer.stop()
    engine.retried = false
    relaunch()
  }

  function relaunch(): void {
    if (engine.running) {
      engine.relaunch = true
      engine.running = false
      killTimer.restart()
    } else if (enabled && !placed) {
      error = "waiting for the weather to say where the sun sets; pick a place in Settings > Bar or set hours in Settings > Display"
    } else engine.running = enabled
  }

  // The weather is otherwise only fetched at startup and when it is looked at. Once
  // one answer is cached this never runs again.
  Timer {
    interval: 60000
    repeat: true
    running: root.enabled && !root.placed && WeatherController.location !== ""
    onTriggered: WeatherController.refresh()
  }

  // wlsunset cycles off -> high -> low -> off on SIGUSR1 and prints the new state;
  // the next signal waits for that line, or two of them could merge into one.
  function applyForce(): void {
    if (!active || engine.signalled || engine.force === force) return
    engine.signalled = true
    engine.signal(10) // SIGUSR1
  }

  function read(line: string): void {
    const temperature = line.match(/^setting temperature to (\d+)/)
    const forced = line.match(/^forcing (high|low) temperature/)
    if (temperature) {
      root.temperature = Number(temperature[1])
      error = ""
      applyForce() // only now is its SIGUSR1 handler known to be installed
    } else if (forced || line.startsWith("disabling forced temperature")) {
      engine.force = forced ? forced[1] : "off"
      engine.signalled = false
      applyForce()
    } else if (/failed|could not|must be/.test(line)) {
      error = line
      // the outputs may still be held by the wlsunset of a shell that just exited
      if (/gamma control/.test(line)) retry()
    }
  }

  function retry(): bool {
    if (engine.retried) return false
    engine.retried = true
    retryTimer.start()
    return true
  }

  Process {
    id: engine
    property string force: "off" // the override wlsunset is in
    property bool signalled: false
    property bool relaunch: false
    property bool retried: false
    property real startedAt: 0

    // the death signal frees the outputs when the shell crashes
    command: ["setpriv", "--pdeathsig", "TERM", "wlsunset", ...root.args.split(" ")]
    stderr: SplitParser { onRead: line => root.read(line.trim()) }
    onStarted: startedAt = Date.now()
    onExited: code => {
      killTimer.stop()
      root.temperature = 0
      force = "off"
      signalled = false
      if (relaunch) {
        relaunch = false
        Qt.callLater(root.relaunch)
      } else if (root.enabled) {
        if (code === 127) {
          root.error = "wlsunset is not installed (pacman -S wlsunset)"
          return
        }
        if (Date.now() - startedAt > 60000) retried = false
        // a compositor restart or a kill: once more before reporting
        if (!root.retry()) root.error = root.error || "wlsunset exited with code " + code
      }
    }
  }

  Timer { id: retryTimer; interval: 1000; onTriggered: root.relaunch() }
  Timer { id: killTimer; interval: 500; onTriggered: engine.signal(9) }
}
