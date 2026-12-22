pragma Singleton
import QtQuick
import Quickshell

// Posts through the shell's own notification server, and holds Quiet Mode.
Singleton {
  property bool dndEnabled: StateStore.get("notification.dnd", false) === true
  onDndEnabledChanged: StateStore.set("notification.dnd", dndEnabled)

  // apps that have notified, and those whose notifications only land in the history
  property var apps: StateStore.get("notification.apps", [])
  property var muted: StateStore.get("notification.muted", [])
  function seen(app: string): void {
    if (app === "" || apps.includes(app)) return
    apps = apps.concat([app]).sort()
    StateStore.set("notification.apps", apps)
  }
  function setMuted(app: string, on: bool): void {
    muted = on ? muted.concat([app]) : muted.filter(a => a !== app)
    StateStore.set("notification.muted", muted)
  }

  function post(summary: string, body = "", icon = "", appName = "Ringo", urgency = 1, timeoutMs = -1): void {
    Quickshell.execDetached(["busctl", "--user", "--", "call", "org.freedesktop.Notifications",
      "/org/freedesktop/Notifications", "org.freedesktop.Notifications", "Notify", "susssasa{sv}i",
      appName, "0", icon, summary, body, "0",
      "1", "urgency", "y", Math.max(0, Math.min(2, urgency)), timeoutMs])
  }
}
