pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Networking

// Wi-Fi generation/band shown as a small number beside the Wi-Fi icon in the bar:
// 5 for 5 GHz / Wi-Fi 5, 6 for Wi-Fi 6 / 6E, 7 for Wi-Fi 7.
Singleton {
    id: root

    property string badge: ""
    property real frequency: 0
    property real rate: 0
    property string generation: ""

    readonly property var devices: Networking.devices.values
    readonly property var wifiDev: devices.find(d => d.type === DeviceType.Wifi) ?? null
    readonly property var wifi: wifiDev ? (wifiDev.networks.values.find(n => n.connected) ?? null) : null
    readonly property bool hasWifi: wifi !== null

    function generationFor(freq: real, rate: real): string {
        if (!freq) return "";
        if (freq >= 5925) return rate >= 2800 ? "Wi-Fi 7" : "Wi-Fi 6E";
        if (freq >= 4900) {
            if (rate >= 2000) return "Wi-Fi 7";
            if (rate >= 1000) return "Wi-Fi 6";
            if (rate >= 700) return "Wi-Fi 5";
            return "Wi-Fi 4";
        }
        if (freq >= 2400) return rate >= 600 ? "Wi-Fi 6" : "Wi-Fi 4";
        return "";
    }
    function badgeFor(freq: real, rate: real): string {
        if (!freq) return "";
        const gen = generationFor(freq, rate);
        if (gen === "Wi-Fi 7") return "7";
        if (gen === "Wi-Fi 6" || gen === "Wi-Fi 6E") return "6";
        if (gen === "Wi-Fi 5") return "5";
        // A 5 GHz connection gets 5 even when its rate is an older Wi-Fi generation.
        if (freq >= 4900) return "5";
        return "";
    }

    function refresh(): void {
        if (!root.hasWifi) {
            root.badge = "";
            root.frequency = 0;
            root.rate = 0;
            root.generation = "";
            return;
        }
        if (!nmcli.running)
            nmcli.run(["env", "LC_ALL=C", "nmcli", "-t", "-f", "IN-USE,FREQ,RATE",
                       "device", "wifi", "list", "--rescan", "no"]);
    }
    onHasWifiChanged: refresh()

    Cmd {
        id: nmcli
        onDone: (out, code) => {
            let freq = 0, rate = 0, active = false;
            if (code === 0) {
                for (const line of out.split("\n")) {
                    const f = line.split(":");
                    if (f.length < 3) continue;
                    const inUse = f[0].trim().toLowerCase();
                    if (inUse === "*" || inUse === "yes" || inUse === "1") {
                        freq = parseFloat(f[1]) || 0;
                        rate = parseFloat(f[2]) || 0;
                        active = true;
                        break;
                    }
                }
            }
            root.frequency = freq;
            root.rate = rate;
            root.generation = active ? root.generationFor(freq, rate) : "";
            root.badge = active ? root.badgeFor(freq, rate) : "";
        }
    }
    Timer {
        interval: 4000
        repeat: true
        running: root.hasWifi
        triggeredOnStart: true
        onTriggered: root.refresh()
    }
}
