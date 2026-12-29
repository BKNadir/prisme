pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Read-only mirror of the DE appearance settings (same keys as config/quickshell/settings.json).
// In preview mode it reads the user's live settings; under greetd it reads the copy stored in
// /var/lib/prisme-greeter/theme.json (written by prisme-greeter-sync).
Singleton {
    id: root

    readonly property var accents: ({
        "bleu":   ["#8ab4ff", "#c4a7ff"],
        "violet": ["#c4a7ff", "#f5a8e0"],
        "rose":   ["#ff9ec7", "#ffb38a"],
        "vert":   ["#8fe3b0", "#7fd6e8"],
        "orange": ["#ffb86b", "#ff8f8f"],
        "cyan":   ["#7fdcf0", "#8ab4ff"]
    })
    readonly property var accentNames: ["bleu", "violet", "rose", "vert", "orange", "cyan"]
    readonly property alias data: adapter

    // Accent colors from the wallpaper (computed by the DE), grey on OLED
    function greyHex(hex: string, mix: real): string {
        const c = Qt.color(hex);
        const v = 0.299 * c.r + 0.587 * c.g + 0.114 * c.b;
        const f = x => Math.round(Math.max(0, Math.min(1, v + (x - v) * mix)) * 255).toString(16).padStart(2, "0");
        return "#" + f(c.r) + f(c.g) + f(c.b);
    }
    readonly property var accentPair: {
        const a = adapter.wallpaperColor1, b = adapter.wallpaperColor2;
        const ok = /^#[0-9a-fA-F]{6}$/.test(a) && /^#[0-9a-fA-F]{6}$/.test(b);
        const pair = ok ? [a, b] : (root.accents[adapter.accent] ?? root.accents["bleu"]);
        return adapter.oled ? [root.greyHex(pair[0], 0.06), root.greyHex(pair[1], 0.06)] : pair;
    }

    readonly property string themePath: {
        const env = Quickshell.env("QS_GREETER_THEME");
        if (env && env !== "") return env;
        const home = Quickshell.env("HOME") || "";
        const live = Quickshell.env("QS_GREETER_LIVE") === "1";
        const dir = Quickshell.env("QS_GREETER_STATE_DIR") || "/var/lib/prisme-greeter";
        return live ? dir + "/theme.json" : home + "/.config/quickshell/settings.json";
    }

    FileView {
        id: file
        path: root.themePath
        watchChanges: true
        printErrors: false
        onFileChanged: reload()

        JsonAdapter {
            id: adapter

            property string accent: "bleu"
            property string wallpaperColor1: ""
            property string wallpaperColor2: ""
            property string uiFont: "Fira Sans"
            property string iconFont: "FiraCode Nerd Font"
            property real transparency: 0.58
            property int radius: 22
            property real textScale: 1.0
            property string animations: "liquide"
            property bool oled: false
            property bool blackWallpaper: false
            property bool clock24h: true
            property string language: "auto"
            property bool tabletUi: true
            property bool oskAuto: true
        }
    }

    Component.onCompleted: file.reload()
}
