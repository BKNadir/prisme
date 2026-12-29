import QtQuick
import Quickshell

// Control center: wallpaper quick actions; the whole gallery opens in its own detached window.
Column {
    id: root
    width: parent ? parent.width : 800
    spacing: 12
    readonly property real w: Math.min(width, 900)
    readonly property var files: WallpaperState.files

    Cmd { id: copy; onDone: WallpaperState.scan() }

    Text {
        text: I18n.t("X_FRAMES", [root.files.length])
        color: Theme.fgDim
        font.family: Theme.font
        font.pixelSize: Theme.fontSize - 2
    }

    Flow {
        width: root.w
        spacing: 8
        CcButton { icon: "󰋩"; text: I18n.t("WALLPAPER_GALLERY"); primary: true; onClicked: ShellState.openWallpaperWindow() }
        CcButton { icon: "󰒝"; text: I18n.t("RANDOM"); onClicked: WallpaperState.random() }
        CcButton { icon: "󰋩"; text: I18n.t("ADD_FROM_PICTURES"); onClicked: pics.run(["sh", "-c", "find \"$(xdg-user-dir PICTURES)\" -maxdepth 3 -type f \\( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' -o -iname '*.webp' \\) | head -300"]) }
        CcButton { icon: "󰉋"; text: I18n.t("OPEN_FOLDER"); onClicked: Quickshell.execDetached(["xdg-open", WallpaperState.dir]) }
    }
    Cmd {
        id: pics
        onDone: out => ShellState.askPick(I18n.t("ADD_WALLPAPER"),
            out.split("\n").filter(f => f).map(f => ({ value: f, label: f.split("/").pop(), hint: f })), "",
            f => { copy.run(["sh", "-c", "mkdir -p \"$2\" && cp -n \"$1\" \"$2/\"", "sh", f, WallpaperState.dir]); WallpaperState.set(f.replace(/.*\//, WallpaperState.dir + "/")); })
    }
}
