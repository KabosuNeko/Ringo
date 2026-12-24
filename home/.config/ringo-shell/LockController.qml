pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pam

// Whether the session is locked. PAM is the only way out of it.
Singleton {
  id: root

  readonly property bool locked: d.locked
  // No reload while locked: dux-qt-runtime 0.4.89 dies on one ("Output is already locked"), and where state.json
  // could not be written it opened the session. A file changed meanwhile is loaded with the next change.
  onLockedChanged: Quickshell.watchFiles = !locked
  readonly property bool authenticating: d.password !== ""
  // LockScreen: the compositor has drawn the lock on every output
  property bool secured: false
  onSecuredChanged: {
    letSleep()
    startFingerprint()
  }

  signal unlockResult(success: bool, message: string)
  // logind says the machine woke up
  signal resumed

  // Boot and login session: logind numbers sessions from scratch every boot, so a
  // session id alone would lock a fresh login after a reboot.
  readonly property string session: {
    const id = Quickshell.env("XDG_SESSION_ID"), boot = bootId.text().trim()
    return id && boot ? boot + "/" + id : ""
  }

  function lock(): void { setLocked(true) }

  function tryUnlock(password: string): void {
    if (authenticating) return
    if (password === "") {
      unlockResult(false, "")
      return
    }
    d.messages = []
    d.password = password
    if (!pam.start()) finish(false)
  }

  // Lets logind suspend, but not before the lock is on screen.
  function letSleep(): void {
    if (d.sleepPending && secured) inhibitor.running = false
  }

  // Three misreads end it until the next password attempt, wake-up or lock.
  readonly property bool fingerprint: finger.active
  function startFingerprint(): void {
    if (secured && locked && Config.s.lockFingerprint && !finger.active) finger.start()
  }

  function setLocked(on: bool): void {
    if (d.locked === on) return
    d.locked = on
    StateStore.set("lock.session", on ? session : undefined)
  }

  function finish(success: bool): void {
    if (!authenticating) return
    d.password = ""
    if (success) {
      finger.abort()
      setLocked(false)
    } else startFingerprint()
    unlockResult(success, d.messages.join("\n"))
  }

  QtObject {
    id: d
    // A reload, restart or crash of the shell comes back locked.
    property bool locked: false
    property string password: ""
    property var messages: []
    property bool sleepPending: false
  }

  Component.onCompleted: d.locked = session !== "" && StateStore.get("lock.session", "") === session

  FileView { id: bootId; path: "/proc/sys/kernel/random/boot_id"; blockLoading: true }

  PamContext {
    id: pam
    config: "system-auth"
    onPamMessage: {
      if (!responseRequired) d.messages.push(message.trim()) // e.g. faillock's "account is locked"
      else if (responseVisible) { // asks for something that is not the password
        abort()
        root.finish(false)
      } else respond(d.password)
    }
    // also emitted after error()
    onCompleted: result => root.finish(result === PamResult.Success)
  }

  // A module that never answers would keep the password field disabled for good.
  Timer {
    interval: 30000
    running: root.authenticating
    onTriggered: {
      pam.abort()
      d.messages = ["The password check did not answer. Try again."]
      root.finish(false)
    }
  }

  // Its own conversation next to the password's, so that neither waits for the other.
  PamContext {
    id: finger
    configDirectory: Quickshell.shellPath("pam")
    config: "fingerprint"
    onCompleted: result => {
      if (result !== PamResult.Success || !root.locked) return
      d.password = "" // drops the outcome of a password still being checked
      pam.abort()
      root.setLocked(false)
      root.unlockResult(true, "")
    }
  }

  // Lid close, the power menu's Sleep and idle suspend all go through logind,
  // which waits for this inhibitor until the lock is on screen.
  Process {
    id: inhibitor
    running: true
    command: ["setpriv", "--pdeathsig", "TERM", "systemd-inhibit", "--what=sleep", "--mode=delay",
              "--who=ringo-shell", "--why=Lock the screen before sleeping", "sleep", "infinity"]
    onExited: {
      if (d.sleepPending) return
      console.warn("lost the logind sleep inhibitor; the lock screen may draw after resume")
      inhibitorRetry.start()
    }
  }

  Process {
    id: logind
    running: true
    command: ["setpriv", "--pdeathsig", "TERM", "gdbus", "monitor", "--system",
              "--dest", "org.freedesktop.login1", "--object-path", "/org/freedesktop/login1"]
    stdout: SplitParser {
      onRead: line => {
        const sleep = line.match(/\.PrepareForSleep \((true|false),\)/)
        if (!sleep) return
        d.sleepPending = sleep[1] === "true"
        if (!d.sleepPending) {
          inhibitor.running = true // for the next suspend
          root.resumed()
          root.startFingerprint()
        } else {
          root.lock()
          root.letSleep() // when it was locked before
        }
      }
    }
    onExited: {
      // the wake-up may have been missed with it
      d.sleepPending = false
      inhibitor.running = true
      restart.start()
    }
  }

  Timer { id: inhibitorRetry; interval: 30000; onTriggered: if (!d.sleepPending) inhibitor.running = true }

  Timer { id: restart; interval: 5000; onTriggered: logind.running = true }
}
