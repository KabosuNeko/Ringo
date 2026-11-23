// Which key-mgmt a new Wi-Fi profile gets: WPA3-only must be "sae", 802.1X must
// be refused rather than sent a password, a WPA2/WPA3 mix stays on "wpa-psk".
#include "WifiNetworkModel.h"

#include <cassert>

int main() {
    assert(WifiNetworkModel::keyMgmtFor(0x0, 0x0, 0x0) == "none");
    assert(WifiNetworkModel::keyMgmtFor(0x1, 0x0, 0x0) == "wep");
    assert(WifiNetworkModel::keyMgmtFor(0x1, 0x0, 0x188) == "wpa-psk");   // WPA2 personal
    assert(WifiNetworkModel::keyMgmtFor(0x1, 0x0, 0x588) == "wpa-psk");   // WPA2/WPA3 transition
    assert(WifiNetworkModel::keyMgmtFor(0x1, 0x0, 0x488) == "sae");       // WPA3 only
    assert(WifiNetworkModel::keyMgmtFor(0x1, 0x0, 0x288) == "wpa-eap");   // eduroam-style
    assert(WifiNetworkModel::keyMgmtFor(0x1, 0x148, 0x0) == "wpa-psk");   // old WPA1
    return 0;
}
