#!/bin/sh
# The Network page and airplane mode, with stub radios and a stub nmcli: what is typed and
# what the user had switched off must survive. Needs Quickshell, not a compositor.
set -eu

QS=${1:-qs}
REPO_DIR=$(cd -- "$(dirname "$0")/.." && pwd)
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT INT TERM

mkdir -p "$TMP/.config" "$TMP/bin"
cp -R "$REPO_DIR/home/.config/ringo-shell" "$TMP/.config/"
SHELL_DIR="$TMP/.config/ringo-shell"
cat >"$TMP/bin/nmcli" <<'EOF'
#!/bin/sh
case "$*" in
    "connection up work") echo "Error: no valid secrets" >&2; exit 4 ;;
    *NAME,TYPE,DEVICE*) echo "work:vpn:" ;;
esac
EOF
printf '#!/bin/sh\nexit 1\n' >"$TMP/bin/busctl"
chmod +x "$TMP/bin/"*

cat >"$SHELL_DIR/WifiController.qml" <<'EOF'
pragma Singleton
import QtQuick
import Quickshell

Singleton {
  component Net: QtObject { property string name; property real signalStrength; property bool connected: false; property bool known: false; property int security: 0 }
  property Net a: Net { name: "a"; signalStrength: 0.9 }
  property Net b: Net { name: "b"; signalStrength: 0.8 }
  property Net c: Net { name: "c"; signalStrength: 0.5 }
  readonly property var networks: [a, b, c].sort((x, y) => y.signalStrength - x.signalStrength)
  property bool enabled: true
  function setEnabled(on: bool): void { enabled = on }
  property var pending: null
  readonly property bool busy: false
  readonly property bool scanning: false
  readonly property string errorMessage: ""
  readonly property string statusText: ""
  readonly property string currentSsid: ""
  function stopScan(): void {}
}
EOF
cat >"$SHELL_DIR/BluetoothController.qml" <<'EOF'
pragma Singleton
import Quickshell

Singleton {
  property bool enabled: false
  function setEnabled(on: bool): void { enabled = on }
  readonly property string currentDeviceName: ""
  readonly property string statusText: ""
}
EOF
cat >"$SHELL_DIR/NightLightController.qml" <<'EOF'
pragma Singleton
import Quickshell

Singleton { property bool enabled: false; property bool active: false; property int temperature: 0; property string error: "" }
EOF

cat >"$SHELL_DIR/radios-test.qml" <<'EOF'
import Quickshell
import QtQuick
import "settings"

ShellRoot {
  id: root
  CcButtons { id: radios }
  Window { visible: true; SetNetwork { id: page } }
  function find(item: Item, test: var): var {
    if (test(item)) return item
    for (const child of item.children) {
      const found = find(child, test)
      if (found) return found
    }
    return null
  }
  function password(): var { return find(page, i => i.secret === true && i.visible) }
  function vpn(): string { return find(page, i => i.label === "VPN")?.hint ?? "no VPN row" }
  function airplane(name: string, wifi: bool, bluetooth: bool): void {
    WifiController.enabled = wifi
    BluetoothController.enabled = bluetooth
    radios.setAirplaneMode(!radios.airplaneMode)
    const off = radios.airplaneMode
    radios.setAirplaneMode(!radios.airplaneMode)
    console.log("AIRPLANE", name, off, WifiController.enabled, BluetoothController.enabled)
  }
  Timer {
    interval: 500; running: true; repeat: true
    property int step: 0
    onTriggered: [
      () => { page.asking = WifiController.c },
      () => {
        const field = root.password()
        const input = root.find(field, i => i instanceof TextInput)
        input.forceActiveFocus()
        input.text = "secret"
        WifiController.b.signalStrength = 0.95 // two other networks change places
      },
      () => {
        console.log("TYPED [" + root.password()?.value + "]", root.find(root.password(), i => i instanceof TextInput).activeFocus)
        root.find(root.find(page, i => i.label === "VPN"), i => i.toggled !== undefined).toggled(true)
      },
      () => {
        console.log("VPN [" + root.vpn() + "]")
        root.airplane("wifi", true, false)
        root.airplane("both", true, true)
        root.airplane("none", false, false)
        Qt.quit()
      }
    ][step++]()
  }
}
EOF

out=$(HOME="$TMP" XDG_CONFIG_HOME="$TMP/.config" XDG_STATE_HOME="$TMP/state" XDG_DATA_DIRS="$TMP/none" PATH="$TMP/bin:$PATH" \
    timeout 12 "$QS" -p "$SHELL_DIR/radios-test.qml" 2>&1) || true
for want in 'TYPED \[secret\] true' 'VPN \[.*no valid secrets' 'AIRPLANE wifi true true false' 'AIRPLANE both true true true' 'AIRPLANE none false false false'; do
    printf '%s\n' "$out" | grep -q "$want" || { printf '%s\n' "$out"; echo "FAIL expected: $want"; exit 1; }
done
printf 'radios: ok\n'
