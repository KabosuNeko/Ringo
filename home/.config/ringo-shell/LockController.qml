pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pam
import IslandBackend

// Whether the session is locked. PAM is the only way out of it.
Singleton {
  id: root

  readonly property bool locked: d.locked
  readonly property bool authenticating: d.password !== ""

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

  // LockScreen calls this once the compositor has drawn the lock on every output.
  function lockSecured(): void {
    if (d.sleepPending) inhibitor.running = false // lets logind suspend
  }

  function setLocked(on: bool): void {
    if (d.locked === on) return
    d.locked = on
    StateStore.set("lock.session", on ? session : "")
    StateStore.flush() // a crash right after locking must still find the lock on disk
  }

  function finish(success: bool): void {
    if (!authenticating) return
    d.password = ""
    if (success) setLocked(false)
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

  // Lid close, the power menu's Sleep and idle suspend all go through logind,
  // which waits for this inhibitor until the lock is on screen.
  Process {
    id: inhibitor
    running: true
    command: ["setpriv", "--pdeathsig", "TERM", "systemd-inhibit", "--what=sleep", "--mode=delay",
              "--who=ringo-shell", "--why=Lock the screen before sleeping", "sleep", "infinity"]
    onExited: if (!d.sleepPending) console.warn("no logind sleep inhibitor; the lock screen may draw after resume")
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
        } else if (root.locked) root.lockSecured()
        else root.lock()
      }
    }
    onExited: restart.start()
  }

  Timer { id: restart; interval: 5000; onTriggered: logind.running = true }
}
