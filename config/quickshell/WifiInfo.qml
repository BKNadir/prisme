pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Networking

// Wi-Fi generation/band shown beside the Wi-Fi icon in the bar:
// a small 6 or 7 for Wi-Fi 6/6E or Wi-Fi 7, and a 5G/6G band mark on high bands.
Singleton {
    id: root

    property string badge: ""
    property string band: ""          // "2.4" | "5" | "6"
    property string bandLabel: ""     // "5G" | "6G"
    property real frequency: 0
    property real rate: 0
    property real bandwidth: 0
    property string generation: ""

    readonly property var devices: Networking.devices.values
    readonly property var wifiDev: devices.find(d => d.type === DeviceType.Wifi) ?? null
    readonly property var wifi: wifiDev ? (wifiDev.networks.values.find(n => n.connected) ?? null) : null
    readonly property bool hasWifi: wifi !== null

    function generationFor(freq: real, rate: real, width: real, sae: bool): string {
        if (!freq) return "";
        if (freq >= 5925) return (rate >= 2800 || width >= 320) ? "Wi-Fi 7" : "Wi-Fi 6E";
        if (freq >= 4900) {
            if (rate >= 2800 || width >= 240) return "Wi-Fi 7";
            if (width >= 160) {
                // Wi-Fi 5 Wave 2 can also use 160 MHz: its 2x2 rate is around 1.7 Gbit/s.
                if (!sae && rate >= 1600 && rate < 2000) return "Wi-Fi 5";
                return "Wi-Fi 6";
            }
            if (rate >= 1000) return "Wi-Fi 6";
            if (rate >= 430) return "Wi-Fi 5";
            if (width >= 80) return "Wi-Fi 5";
            return "Wi-Fi 4";
        }
        if (freq >= 2400) return rate >= 500 ? "Wi-Fi 6" : "Wi-Fi 4";
        return "";
    }
    function badgeFor(gen: string): string {
        if (gen === "Wi-Fi 7") return "7";
        if (gen === "Wi-Fi 6" || gen === "Wi-Fi 6E") return "6";
        return "";
    }
    function bandFor(freq: real): string {
        if (freq >= 5925) return "6";
        if (freq >= 4900) return "5";
        if (freq >= 2400) return "2.4";
        return "";
    }

    function refresh(): void {
        if (!root.hasWifi) {
            root.badge = "";
            root.band = "";
            root.bandLabel = "";
            root.frequency = 0;
            root.rate = 0;
            root.bandwidth = 0;
            root.generation = "";
            return;
        }
        if (!nmcli.running)
            nmcli.run(["env", "LC_ALL=C", "nmcli", "-t", "-f", "IN-USE,FREQ,RATE,BANDWIDTH,SECURITY,RSN-FLAGS",
                       "device", "wifi", "list", "--rescan", "no"]);
    }
    onHasWifiChanged: refresh()

    Cmd {
        id: nmcli
        onDone: (out, code) => {
            let freq = 0, rate = 0, width = 0, active = false, secure = "";
            if (code === 0) {
                for (const line of out.split("\n")) {
                    const f = line.split(":");
                    if (f.length < 3) continue;
                    const inUse = f[0].trim().toLowerCase();
                    if (inUse === "*" || inUse === "yes" || inUse === "1") {
                        freq = parseFloat(f[1]) || 0;
                        rate = parseFloat(f[2]) || 0;
                        width = parseFloat(f[3]) || 0;
                        secure = ((f[4] ?? "") + " " + (f[5] ?? "")).toLowerCase();
                        active = true;
                        break;
                    }
                }
            }
            const gen = active ? root.generationFor(freq, rate, width, /sae|wpa3/.test(secure)) : "";
            const band = active ? root.bandFor(freq) : "";
            root.frequency = freq;
            root.rate = rate;
            root.bandwidth = width;
            root.generation = gen;
            root.badge = active ? root.badgeFor(gen) : "";
            root.band = band;
            root.bandLabel = band === "5" ? "5G" : band === "6" ? "6G" : "";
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
