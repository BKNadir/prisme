pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Greetd

// Runtime information for the greeter: user, host name, wallpaper and power actions.
// In preview mode it reads the live session values; under greetd it reads the files
// prepared by prisme-greeter-sync in /var/lib/prisme-greeter/.
Singleton {
    id: root

    // Live under greetd (GREETD_SOCK is set); QS_GREETER_FORCE_LIVE is a debugging aid.
    readonly property bool live: (Greetd.available || Quickshell.env("QS_GREETER_FORCE_LIVE") === "1")
                                 && Quickshell.env("QS_GREETER_DEMO") !== "1"
    property string user: ""
    property string hostname: ""
    property string wallpaper: ""
    property bool face: false
    property bool finger: false
    property string osId: "linux"
    property string osName: "Linux"

    readonly property string osIcon: {
        const glyphs = {
            arch: 0xf08c7, archarm: 0xf08c7, archlinux: 0xf08c7, cachyos: 0xf08c7,
            debian: 0xf08da, raspbian: 0xf08da, devuan: 0xf08da,
            ubuntu: 0xf0548, pop: 0xf0548, linuxmint: 0xf0548, elementary: 0xf0548, zorin: 0xf0548,
            nixos: 0xf313,
            fedora: 0xf30a, nobara: 0xf30a,
            opensuse: 0xf314, "opensuse-tumbleweed": 0xf314, "opensuse-leap": 0xf314, suse: 0xf314,
            manjaro: 0xf312, endeavouros: 0xf322, garuda: 0xf337, artix: 0xf31f,
            gentoo: 0xf30d, alpine: 0xf300, void: 0xf32e, kali: 0xf327,
            mx: 0xf33f, parrot: 0xf329, slackware: 0xf318, freebsd: 0xf30c
        };
        return String.fromCodePoint(glyphs[root.osId.toLowerCase()] ?? 0xf31a);
    }

    // Emitted in preview mode instead of executing a real power action
    signal simulated(string action)

    function power(action: string): void {
        if (root.live) {
            const cmd = action === "suspend" ? "suspend" : action;
            Quickshell.execDetached(["systemctl", cmd]);
        } else {
            root.simulated(action);
        }
    }

    Process {
        id: info
        command: ["sh", "-c",
            'set -u\n' +
            'home="${HOME:-/root}"\n' +
            'dir="${QS_GREETER_STATE_DIR:-/var/lib/prisme-greeter}"\n' +
            'live="${QS_GREETER_LIVE:-0}"\n' +
            'if [ "$live" = 1 ]; then\n' +
            '  user=""\n' +
            '  [ -r "$dir/last-user" ] && user=$(head -n1 "$dir/last-user")\n' +
            '  wall=""\n' +
            '  for f in "$dir/wallpaper" "$dir"/wallpaper.*; do [ -f "$f" ] && wall="$f" && break; done\n' +
            'else\n' +
            '  user=$(id -un 2>/dev/null || true)\n' +
            '  wall=""\n' +
            '  f=$(ls -t "$home"/.local/state/quickshell/by-shell/*/wallpaper.txt 2>/dev/null | head -n1)\n' +
            '  [ -n "$f" ] && wall=$(head -n1 "$f")\n' +
            'fi\n' +
            '[ -n "${QS_GREETER_USER:-}" ] && user="$QS_GREETER_USER"\n' +
            '[ -n "${QS_GREETER_WALLPAPER:-}" ] && wall="$QS_GREETER_WALLPAPER"\n' +
            'host=$(hostname 2>/dev/null || cat /etc/hostname 2>/dev/null || true)\n' +
            'face=0; [ -f "$dir/face" ] && face=1\n' +
            'finger=0; [ -f "$dir/finger" ] && finger=1\n' +
            'osid=$( (. /etc/os-release 2>/dev/null; echo "${ID:-linux}") )\n' +
            'osname=$( (. /etc/os-release 2>/dev/null; echo "${PRETTY_NAME:-${NAME:-Linux}}") )\n' +
            'printf "%s\\n%s\\n%s\\n%s\\n%s\\n%s\\n%s\\n" "$user" "$host" "$wall" "$face" "$osid" "$osname" "$finger"\n']
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = text.split("\n");
                root.user = (lines[0] ?? "").trim();
                root.hostname = (lines[1] ?? "").trim();
                root.wallpaper = (lines[2] ?? "").trim();
                root.face = (lines[3] ?? "").trim() === "1";
                root.osId = (lines[4] ?? "linux").trim() || "linux";
                root.osName = (lines[5] ?? "Linux").trim() || "Linux";
                root.finger = (lines[6] ?? "").trim() === "1";
            }
        }
    }

    Component.onCompleted: info.running = true
}
