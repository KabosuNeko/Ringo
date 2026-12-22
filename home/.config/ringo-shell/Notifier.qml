pragma Singleton
import QtQuick
import Quickshell

// Posts through the shell's own notification server, and holds Quiet Mode.
Singleton {
  property bool dndEnabled: StateStore.get("notification.dnd", false) === true
  onDndEnabledChanged: StateStore.set("notification.dnd", dndEnabled)

  function post(summary: string, body = "", icon = "", appName = "Ringo", urgency = 1, timeoutMs = -1): void {
    Quickshell.execDetached(["busctl", "--user", "--", "call", "org.freedesktop.Notifications",
      "/org/freedesktop/Notifications", "org.freedesktop.Notifications", "Notify", "susssasa{sv}i",
      appName, "0", icon, summary, body, "0",
      "1", "urgency", "y", Math.max(0, Math.min(2, urgency)), timeoutMs])
  }
}
