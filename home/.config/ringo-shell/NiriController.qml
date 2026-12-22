pragma Singleton
import Quickshell

// Session and power actions.
Singleton {
  function niri(action: string): void { Quickshell.execDetached(["niri", "msg", "action", action]) }

  function quit(): void { niri("quit") }
  function powerOffMonitors(): void { niri("power-off-monitors") }
  function powerOnMonitors(): void { niri("power-on-monitors") }

  function suspend(): void { Quickshell.execDetached(["systemctl", "suspend"]) }
  function reboot(): void { Quickshell.execDetached(["systemctl", "reboot"]) }
  function powerOff(): void { Quickshell.execDetached(["systemctl", "poweroff"]) }
}
