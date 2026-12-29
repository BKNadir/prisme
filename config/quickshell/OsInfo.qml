pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// The distribution this session runs on, read from /etc/os-release: its name and Nerd Font icon.
Singleton {
    id: root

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

    Process {
        id: proc
        command: ["sh", "-c",
            '. /etc/os-release 2>/dev/null\n' +
            'printf "%s\\n%s\\n" "${ID:-linux}" "${PRETTY_NAME:-${NAME:-Linux}}"\n']
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = text.split("\n");
                root.osId = (lines[0] ?? "linux").trim() || "linux";
                root.osName = (lines[1] ?? "Linux").trim() || "Linux";
            }
        }
    }

    Component.onCompleted: proc.running = true
}
