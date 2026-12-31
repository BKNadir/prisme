import QtQuick
import Quickshell
import Quickshell.Io

// Galerie complète des fonds d'écran, dans une fenêtre à part, toujours flottante.
//   Bouton « Tous les fonds d'écran » (Réglages → Apparence)   |   qs ipc call wallpapers toggle | open | close
FloatingWindow {
    id: win

    readonly property bool open: ShellState.wallpaperWindowOpen
    title: I18n.t("WALLPAPERS")
    implicitWidth: 1180
    implicitHeight: 800
    minimumSize: Qt.size(760, 480)
    color: "transparent"
    visible: open || card.opacity > 0.01

    function close(): void { ShellState.wallpaperWindowOpen = false; }
    onClosed: ShellState.wallpaperWindowOpen = false
    onOpenChanged: if (open) {
        win.requested = 12;
        WallpaperState.scan();
        focusTimer.restart();
    }
    Timer { id: focusTimer; interval: 60; onTriggered: card.forceActiveFocus() }

    readonly property var files: WallpaperState.files
    // Qt decodes the most recently requested image first: request them in small batches
    property int requested: 12
    Timer {
        interval: 120
        repeat: true
        running: win.open && win.requested < win.files.length
        onTriggered: win.requested += 12
    }

    IpcHandler {
        target: "wallpapers"
        function toggle(): void {
            if (ShellState.wallpaperWindowOpen && !MinimizedState.bring(win.title)) win.close();
            else ShellState.openWallpaperWindow();
        }
        function open(): void { ShellState.openWallpaperWindow(); }
        function close(): void { win.close(); }
    }

    Cmd { id: copy; onDone: WallpaperState.scan() }
    Cmd {
        id: pics
        onDone: out => ShellState.askPick(I18n.t("ADD_WALLPAPER"),
            out.split("\n").filter(f => f).map(f => ({ value: f, label: f.split("/").pop(), hint: f })), "",
            f => { copy.run(["sh", "-c", "mkdir -p \"$2\" && cp -n \"$1\" \"$2/\"", "sh", f, WallpaperState.dir]); WallpaperState.set(f.replace(/.*\//, WallpaperState.dir + "/")); })
    }

    Glass {
        id: card
        strong: true
        framed: true
        anchors.fill: parent
        focus: true
        LayoutMirroring.enabled: I18n.rtl
        LayoutMirroring.childrenInherit: true
        opacity: win.open ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Animations.med; easing.type: Easing.OutCubic } }
        Keys.onEscapePressed: win.close()

        // ---- En-tête
        Item {
            id: header
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.leftMargin: 18
            anchors.rightMargin: 14
            height: 56

            Row {
                anchors.verticalCenter: parent.verticalCenter
                spacing: 10
                Rectangle {
                    width: 30; height: 30; radius: 15
                    color: Theme.accentSoftOn(QsWindow.window?.screen?.name ?? "")
                    Text { anchors.centerIn: parent; text: "󰋩"; color: Theme.accentOn(QsWindow.window?.screen?.name ?? ""); font.family: Theme.iconFont; font.pixelSize: 16 }
                }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: I18n.t("WALLPAPERS")
                    color: Theme.fg
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSize + 3
                    font.weight: Font.DemiBold
                }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: win.files.length > 0
                    text: I18n.t("X_FRAMES", [win.files.length])
                    color: Theme.fgDim
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSize - 2
                }
            }

            WinButtons {
                anchors.right: closeBtn.left
                anchors.verticalCenter: parent.verticalCenter
                full: win.fullscreen
            }
            MouseArea {
                id: closeBtn
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                width: 34; height: 34
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: win.close()
                Rectangle { anchors.fill: parent; radius: 17; color: closeBtn.containsMouse ? Theme.surfaceHi : "transparent" }
                Text { anchors.centerIn: parent; text: "󰅖"; color: Theme.fg; font.family: Theme.iconFont; font.pixelSize: 17 }
            }
        }

        // ---- Actions
        Flow {
            id: actions
            anchors.top: header.bottom
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.leftMargin: 18
            anchors.rightMargin: 18
            spacing: 8

            CcButton { icon: "󰒝"; text: I18n.t("RANDOM"); primary: true; onClicked: WallpaperState.random() }
            CcButton { icon: "󰋩"; text: I18n.t("ADD_FROM_PICTURES"); onClicked: pics.run(["sh", "-c", "find \"$(xdg-user-dir PICTURES)\" -maxdepth 3 -type f \\( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' -o -iname '*.webp' \\) | head -300"]) }
            CcButton { icon: "󰉋"; text: I18n.t("OPEN_FOLDER"); onClicked: Quickshell.execDetached(["xdg-open", WallpaperState.dir]) }
        }

        // ---- Galerie, défilante
        Flickable {
            id: flick
            anchors.top: actions.bottom
            anchors.topMargin: 14
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.leftMargin: 18
            anchors.rightMargin: 18
            anchors.bottomMargin: 18
            clip: true
            contentWidth: width
            contentHeight: grid.implicitHeight
            boundsBehavior: Flickable.StopAtBounds

            Grid {
                id: grid
                width: flick.width
                columns: Math.max(2, Math.floor(width / 230))
                spacing: 12
                readonly property real cellW: (width - (columns - 1) * spacing) / columns

                Repeater {
                    model: win.files
                    delegate: MouseArea {
                        id: tile
                        required property int index
                        required property string modelData
                        readonly property bool current: modelData === WallpaperState.path
                        width: grid.cellW
                        height: width * 9 / 16
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: WallpaperState.set(modelData)
                        scale: pressed ? 0.96 : containsMouse ? 1.03 : 1
                        Behavior on scale {
                            enabled: Animations.animOn
                            SpringAnimation { spring: 5 * Animations.sk; damping: Math.min(1, 0.3 * Animations.dk) }
                        }

                        Rectangle {
                            anchors.fill: parent
                            radius: Theme.radius - 4
                            color: Theme.surface
                            clip: true
                            Image {
                                property bool useOriginal: false
                                anchors.fill: parent
                                source: tile.index >= win.requested ? ""
                                    : "file://" + (useOriginal ? tile.modelData : WallpaperState.thumb(tile.modelData))
                                onStatusChanged: if (status === Image.Error && !useOriginal) useOriginal = true
                                sourceSize.width: 360
                                asynchronous: true
                                cache: true
                                fillMode: Image.PreserveAspectCrop
                            }
                        }
                        Rectangle {
                            anchors.fill: parent
                            radius: Theme.radius - 4
                            color: "transparent"
                            border.width: tile.current ? 3 : 1
                            border.color: tile.current ? Theme.accentOn(QsWindow.window?.screen?.name ?? "") : Theme.border
                        }
                        Rectangle {
                            visible: tile.current
                            anchors.right: parent.right
                            anchors.top: parent.top
                            anchors.margins: 8
                            width: 26; height: 26; radius: 13
                            color: Theme.accentOn(QsWindow.window?.screen?.name ?? "")
                            Text { anchors.centerIn: parent; text: "󰄬"; color: Theme.accentInk; font.family: Theme.iconFont; font.pixelSize: 15 }
                        }
                    }
                }
            }
        }
    }
}
