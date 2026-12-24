pragma Singleton
import Quickshell

// Holds off dimming, locking and sleeping while on; shell.qml has the inhibitor.
Singleton {
  property bool on: false
}
