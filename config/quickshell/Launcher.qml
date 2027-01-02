import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland

// The launcher (mode "apps"): a home with the applications, and a search that also finds windows, settings and files.
// The clipboard history (mode "clip", with cliphist) uses the same card.
PanelWindow {
    id: win

    readonly property bool open: ShellState.launcherOpen
    readonly property bool clipMode: ShellState.launcherMode === "clip"
    property var clipLines: []
    property bool closing: false
    readonly property bool start: !clipMode && Settings.data.launcherType === "start"
    readonly property bool showSearch: clipMode || Settings.data.launcherSearch
    readonly property real searchSpace: showSearch ? 60 : 0
    readonly property string animKind: Settings.data.launcherAnim
    readonly property bool animMotion: animKind === "zoom" || animKind === "fade" || animKind === "slide"
    readonly property int revealOpenMs: Animations.animOn && animMotion ? Animations.med : 0
    readonly property int revealCloseMs: Animations.animOn && animMotion ? Animations.fast : 0
    readonly property int closeMs: !Animations.animOn || animKind === "none" ? 0
        : card.unroll ? 450 : Animations.fast

    visible: open || closing
    onOpenChanged: {
        if (open) {
            closing = false;
            closingTimer.stop();
            ShellState.leftIslandHidden = card.unroll && !win.start;
            search.text = "";
            armed = "";
            remover.entry = null;
            home.usual = finder.top(home.columns);     // not while it is open: tiles would move under the pointer
            home.reset();
            clip.reset();
            search.forceActiveFocus();
            if (clipMode) clipProc.running = true;
        } else if (closeMs === 0) {
            closing = false;
            ShellState.leftIslandHidden = false;
        } else {
            closing = true;
            closingTimer.restart();
        }
    }
    Component.onCompleted: if (open) ShellState.leftIslandHidden = card.unroll && !win.start
    Timer {
        id: closingTimer
        interval: win.closeMs + 20
        onTriggered: {
            win.closing = false;
            ShellState.leftIslandHidden = false;
        }
    }
    screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]
    anchors { top: true; left: true; right: true }
    implicitHeight: win.screen ? win.screen.height : 1080
    color: "transparent"
    mask: win.open ? cardMask : emptyMask
    Region { id: emptyMask }
    Region { id: cardMask; Region { item: card } }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    WlrLayershell.namespace: "qs-launcher"

    function close(): void { ShellState.launcherOpen = false; }

    readonly property bool searching: !clipMode && finder.q !== ""
    readonly property var clips: {
        const q = search.text.trim().toLowerCase();
        return clipMode ? clipLines.filter(l => q === "" || l.toLowerCase().includes(q)).slice(0, 100) : [];
    }
    property string armed: ""      // what would close the session waits for a second Enter

    Finder {
        id: finder
        active: win.open && !win.clipMode
        query: search.text
    }

    function paste(index: int): void {
        if (clips[index] === undefined) return;
        Quickshell.execDetached(["sh", "-c", "printf '%s' \"$1\" | cliphist decode | wl-copy", "sh", clips[index]]);
        close();
    }
    function launch(entry: var): void {
        if (!entry) return;
        close();
        finder.start(entry);
    }
    function activate(index: int): void {
        const row = finder.rows[index];
        if (!row) return;
        if (row.twice && armed !== row.key) { armed = row.key; return; }
        close();
        row.run();
    }
    // The application chosen now, for the Delete key
    function chosen(): var { return searching ? finder.rows[results.index]?.entry : home.entryAt(home.index); }

    Process {
        id: clipProc
        command: ["cliphist", "list"]
        stdout: StdioCollector {
            onStreamFinished: win.clipLines = text.split("\n").filter(l => l.length > 0)
        }
    }

    HyprlandFocusGrab {
        // Le clavier tactile fait partie de la zone : le toucher ne ferme pas ce menu
        windows: ShellState.oskOpen && ShellState.oskWindow ? [win, ShellState.oskWindow] : [win]
        active: win.open
        onCleared: win.close()
    }

    // La carte naît à la forme exacte de l'îlot gauche puis glisse au centre (ou se déroule sous l'îlot).
    Glass {
        id: card
        strong: true
        readonly property bool open: win.open
        readonly property bool unroll: Animations.animOn && win.animKind === "unroll"
        readonly property bool zoom: win.animKind === "zoom" && !unroll
        readonly property bool slide: win.animKind === "slide" && !unroll
        readonly property bool fade: win.animKind === "fade" && !unroll
        readonly property real finalW: win.clipMode ? (Theme.touch ? 720 : 640)
            : win.start ? Math.min(win.width - 2 * Theme.gap - 16, Theme.touch ? 520 : 460)
            : Math.min(win.width - 40, Theme.touch ? 800 : 740)
        readonly property real maxH: win.clipMode ? 500
            : win.start ? Math.max(240, Math.min(win.height - Theme.barExtent - 2 * Theme.gap - 16, 620))
            : Math.min(win.height - 160, 620)
        // As tall as what it shows, up to this
        readonly property real fullH: ShellState.oskOpen ? 440 : win.clipMode ? 500
            : Math.min(maxH, 32 + win.searchSpace + (win.searching ? results.wanted : home.wanted + 28))
        readonly property real finalH: win.clipMode ? fullH : Math.max(remover.entry ? 400 : 0, fullH)
        readonly property real finalX: win.start
            ? Math.max(Theme.gap, Math.min(win.width - finalW - Theme.gap, (Theme.barPill ? ShellState.barLeftX : Theme.gap)))
            : (win.width - finalW) / 2
        // Clavier tactile ouvert : le lanceur se place de l'autre côté de la barre, au-dessus du clavier
        readonly property real finalY: win.start
            ? (Theme.barBottom ? win.height - Theme.barExtent - Theme.gap - finalH : Theme.barExtent + Theme.gap)
            : ShellState.oskOpen
                ? (Theme.barBottom ? win.height - Theme.barExtent - Theme.gap - fullH : Theme.barExtent + Theme.gap)
                : (win.height - fullH) / 2
        readonly property real edgeY: Theme.barBottom
            ? (Theme.barFlush ? win.height - islandH : win.height - Theme.gap - islandH)
            : (Theme.barFlush ? 0 : Theme.gap)
        readonly property real edgeX: Theme.barPill ? ShellState.barLeftX : Theme.gap
        readonly property real islandW: ShellState.barLeftWidth > 1 ? ShellState.barLeftWidth : 130
        readonly property real islandH: Theme.barVisual
        readonly property real slideOffset: slide ? (1 - reveal) * (Theme.barBottom ? 26 : -26) : 0
        property real cardProgress: open ? 1 : 0
        property real reveal: open ? 1 : 0
        visible: open || win.closing

        x: open || !unroll ? finalX : edgeX
        y: (open || !unroll ? finalY : win.start ? finalY : edgeY) + slideOffset
        width: open || !unroll ? finalW : islandW
        height: open || !unroll ? finalH : win.start ? 0 : islandH
        radius: open || !unroll || win.start ? Theme.radiusLg : islandH / 2
        opacity: zoom || slide || fade ? reveal : 1
        scale: zoom ? 0.86 + 0.14 * reveal : 1
        transformOrigin: win.start ? Item.TopLeft : Item.Center
        clip: true

        Behavior on x {
            enabled: Animations.animOn && card.unroll
            SpringAnimation { spring: 3.5 * Animations.sk; damping: Math.min(1, 0.34 * Animations.dk); epsilon: 0.5 }
        }
        Behavior on y {
            enabled: Animations.animOn && card.unroll
            SpringAnimation { spring: 3.5 * Animations.sk; damping: Math.min(1, 0.34 * Animations.dk); epsilon: 0.5 }
        }
        Behavior on width {
            enabled: Animations.animOn && card.unroll
            SpringAnimation { spring: 4 * Animations.sk; damping: Math.min(1, 0.34 * Animations.dk); epsilon: 0.5 }
        }
        Behavior on height {
            enabled: Animations.animOn && card.unroll
            SpringAnimation { spring: 4 * Animations.sk; damping: Math.min(1, 0.34 * Animations.dk); epsilon: 0.5 }
        }
        Behavior on radius { NumberAnimation { duration: Animations.med; easing.type: Easing.OutCubic } }
        Behavior on reveal {
            NumberAnimation {
                duration: card.open ? win.revealOpenMs : win.revealCloseMs
                easing.type: card.open ? Easing.OutCubic : Easing.InCubic
            }
        }
        Behavior on cardProgress {
            NumberAnimation {
                duration: card.open ? Math.round(Animations.slow * 0.85) : Animations.med
                easing.type: card.open ? Easing.OutCubic : Easing.InCubic
            }
        }

        // Ancien contenu de l'îlot : glisse vers le haut à l'intérieur de la carte.
        Image {
            z: 1
            visible: ShellState.leftIslandShot !== null && width > 0
            width: ShellState.leftIslandShotW
            height: ShellState.leftIslandShotH
            source: ShellState.leftIslandShot ? ShellState.leftIslandShot.url : ""
            x: (card.width - width) / 2
            y: card.islandH / 2 - height / 2
                - card.cardProgress * (card.islandH / 2 + height)
            smooth: true
        }

        Item {
            width: card.finalW - 32
            height: Math.max(0, (win.open || !card.unroll ? card.height : card.finalH) - 32)
            x: (card.width - width) / 2
            // Le contenu monte du bas à l'ouverture (centré), ou reste en haut quand le menu se déroule sous l'îlot.
            y: card.unroll && !win.start ? (card.height - height) / 2 + (1 - card.cardProgress) * height : 16
            opacity: card.unroll && win.start ? card.cardProgress : 1
            clip: true

        Column {
            anchors.fill: parent
            spacing: win.showSearch ? 12 : 0
            opacity: 1 - remover.opacity

            // Champ de recherche (masqué mais toujours focalisé : taper cherche quand même)
            Rectangle {
                width: parent.width
                height: win.showSearch ? 48 : 0
                opacity: win.showSearch ? 1 : 0
                clip: true
                radius: Theme.radius
                color: Theme.surface
                border.width: win.showSearch ? 1 : 0
                border.color: search.activeFocus ? Theme.accentLineOn(QsWindow.window?.screen?.name ?? "") : Theme.border
                Behavior on border.color { ColorAnimation { duration: Animations.med } }

                Text {
                    id: searchIcon
                    anchors.left: parent.left
                    anchors.leftMargin: 16
                    anchors.verticalCenter: parent.verticalCenter
                    text: win.clipMode ? "󰅌" : "󰍉"
                    color: Theme.accentOn(QsWindow.window?.screen?.name ?? "")
                    font.family: Theme.iconFont
                    font.pixelSize: 18
                }

                TextInput {
                    id: search
                    anchors.left: searchIcon.right
                    anchors.right: count.left
                    anchors.leftMargin: 12
                    anchors.rightMargin: 12
                    anchors.verticalCenter: parent.verticalCenter
                    color: Theme.fg
                    selectionColor: Theme.accentOn(QsWindow.window?.screen?.name ?? "")
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSize + 3
                    clip: true
                    onTextChanged: { win.armed = ""; results.reset(); clip.reset(); }

                    Text {
                        anchors.fill: parent
                        visible: search.text === ""
                        text: win.clipMode ? I18n.t("SEARCH_CLIPBOARD") : I18n.t("LAUNCH_SEARCH")
                        color: Theme.fgDim
                        font: search.font
                    }

                    Keys.onPressed: event => {
                        const k = event.key, enter = k === Qt.Key_Return || k === Qt.Key_Enter;
                        const down = k === Qt.Key_Down || k === Qt.Key_Tab, up = k === Qt.Key_Up || k === Qt.Key_Backtab;
                        event.accepted = true;
                        if (remover.entry) { remover.key(k); return; }
                        if (k === Qt.Key_Escape) {
                            // First back to the home, then out
                            if (win.searching) search.text = ""; else win.close();
                        } else if (win.clipMode && (down || up)) clip.step(down ? 1 : -1);
                        else if (win.clipMode && enter) win.paste(clip.index);
                        else if (win.clipMode) event.accepted = false;
                        else if (k === Qt.Key_Delete && cursorPosition === text.length && win.chosen()) remover.open(win.chosen());
                        else if (win.searching && (down || up)) { win.armed = ""; results.step(down ? 1 : -1); }
                        else if (win.searching && enter) win.activate(results.index);
                        else if (!win.searching && enter) win.launch(home.entryAt(home.index));
                        else if (!win.searching && (down || up || k === Qt.Key_Left || k === Qt.Key_Right))
                            home.move(k === Qt.Key_Tab ? Qt.Key_Right : k === Qt.Key_Backtab ? Qt.Key_Left : k);
                        else event.accepted = false;
                    }
                }

                Text {
                    id: count
                    anchors.right: parent.right
                    anchors.rightMargin: 16
                    anchors.verticalCenter: parent.verticalCenter
                    text: win.clipMode ? win.clips.length : win.searching ? finder.rows.length : home.shownApps.length
                    color: Theme.fgDim
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSize - 2
                }
            }

            Item {
                width: parent.width
                height: parent.height - win.searchSpace

                LauncherClip {
                    id: clip
                    anchors.fill: parent
                    visible: win.clipMode
                    lines: win.clips
                    onPaste: index => win.paste(index)
                }
                LauncherHome {
                    id: home
                    anchors.fill: parent
                    anchors.bottomMargin: 24
                    apps: finder.apps
                    running: finder.running
                    showCategories: Settings.data.launcherCategories
                    categoryPos: Settings.data.launcherCatPos
                    viewMode: Settings.data.launcherView
                    enabled: visible && !remover.entry
                    opacity: !win.clipMode && !win.searching ? 1 : 0
                    visible: opacity > 0.01 && !win.clipMode
                    scale: 0.97 + 0.03 * opacity
                    Behavior on opacity { NumberAnimation { duration: Animations.fast } }
                    onLaunch: entry => win.launch(entry)
                    onAsk: entry => remover.open(entry)
                }
                Text {
                    visible: home.visible
                    opacity: home.opacity * 0.8
                    anchors.bottom: parent.bottom
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: I18n.t("UNINSTALL_HINT")
                    color: Theme.fgDim
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSize - 3
                }
                LauncherResults {
                    id: results
                    anchors.fill: parent
                    visible: win.searching
                    rows: finder.rows
                    armed: win.armed
                    onActivate: index => win.activate(index)
                    onAsk: entry => remover.open(entry)
                }
            }
        }
        LauncherRemove {
            id: remover
            anchors.fill: parent
            onClosed: done => { entry = null; if (done) win.close(); }
        }
        }
    }
}
