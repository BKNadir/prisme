import QtQuick
import QtQuick.Layouts
import QtQuick.Shapes
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Widgets
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower
import Quickshell.Services.SystemTray
import Quickshell.Networking
import Quickshell.Bluetooth

// Barre flottante en trois îlots de verre : [lanceur + workspaces] [horloge + média] [tray + statut]
PanelWindow {
    id: bar

    readonly property bool atBottom: Theme.barBottom
    readonly property string mode: Theme.barMode
    readonly property bool unified: Theme.barUnified
    readonly property bool edge: Theme.barEdge
    readonly property bool convex: Theme.barConvex
    readonly property bool grouped: Theme.barGrouped
    readonly property bool attachedIsland: Theme.barIslandAttached
    readonly property bool islandsMode: bar.mode === "islands"
    readonly property bool pillMode: bar.grouped || bar.attachedIsland
    readonly property bool longSurface: bar.unified || bar.edge || bar.pillMode
    readonly property bool flush: bar.edge || bar.convex || bar.attachedIsland
    readonly property int surfaceH: Theme.barVisual
    readonly property int surfaceY: atBottom ? (flush ? height - surfaceH : height - Theme.gap - surfaceH) : (flush ? 0 : Theme.gap)
    readonly property int contentY: surfaceY

    // Compact single pill, or convex shape: one top bridge with three rounded lobes on the screen edge
    readonly property int groupedPad: 8
    readonly property int groupedGap: 2
    readonly property real groupedWidth: leftIsland.width + groupedGap + centerIsland.width + groupedGap + rightIsland.width
    readonly property real groupedX: Math.max(Theme.gap, Math.round((bar.width - groupedWidth) / 2))
    readonly property int convexPad: 16
    readonly property int convexFw: 18
    readonly property int convexTb: 3
    readonly property int convexFh: 10
    readonly property int convexBr: Math.min(14, Math.round(Theme.radiusLg * 0.65))
    readonly property int edgeSide: 6
    readonly property int edgeFoot: Theme.barEdgeFoot
    readonly property int edgeFootW: Math.max(7, Math.round(edgeFoot * 1.5))
    readonly property int islandPad: 10
    readonly property int islandInnerPad: 14
    readonly property int islandR: Math.max(6, Math.min(14, Math.round((bar.surfaceH - edgeFoot) / 2)))
    readonly property int edgeContentOffset: (bar.edge || bar.islandsMode) ? (bar.atBottom ? Math.round(edgeFoot / 2) : -Math.round(edgeFoot / 2)) : 0
    function leftIslandPath(w, h, f, fw, r) {
        if (w <= 0 || h <= 0) return "";
        const mid = h - f, c = 0.5523, rr = Math.min(r, mid / 2, w / 2);
        let p = "M 0 0 ";
        p += "L " + (w - rr) + " 0 ";
        p += "Q " + w + " 0, " + w + " " + rr + " ";
        p += "L " + w + " " + (mid - rr) + " ";
        p += "Q " + w + " " + mid + ", " + (w - rr) + " " + mid + " ";
        p += "L " + fw + " " + mid + " ";
        p += "C " + ((1 - c) * fw) + " " + mid + ", 0 " + (h - c * f) + ", 0 " + h + " Z";
        return p;
    }
    function rightIslandPath(w, h, f, fw, r) {
        if (w <= 0 || h <= 0) return "";
        const mid = h - f, c = 0.5523, rr = Math.min(r, mid / 2, w / 2);
        let p = "M " + w + " 0 ";
        p += "L " + rr + " 0 ";
        p += "Q 0 0, 0 " + rr + " ";
        p += "L 0 " + (mid - rr) + " ";
        p += "Q 0 " + mid + ", " + rr + " " + mid + " ";
        p += "L " + (w - fw) + " " + mid + " ";
        p += "C " + (w - (1 - c) * fw) + " " + mid + ", " + w + " " + (h - c * f) + ", " + w + " " + h + " Z";
        return p;
    }
    function edgePath(w, h, f, fw) {
        if (w <= 0 || h <= 0) return "";
        const mid = h - f;
        const c = 0.5523;
        let p = "M 0 0 ";
        p += "L " + w + " 0 ";
        p += "L " + w + " " + h + " ";
        p += "C " + w + " " + (h - c * f) + ", " + (w - (1 - c) * fw) + " " + mid + ", " + (w - fw) + " " + mid + " ";
        p += "L " + fw + " " + mid + " ";
        p += "C " + ((1 - c) * fw) + " " + mid + ", 0 " + (h - c * f) + ", 0 " + h + " Z";
        return p;
    }
    function convexPath(w, h, lW, cX, cW, rW, tb, fw, fh, br, cH) {
        if (w <= 0 || h <= 0) return "";
        const bh = h, cr = Math.min(br, cH / 2), rX = w - rW;
        let p = "M 0 0 ";
        p += "L 0 " + (bh - br) + " ";
        p += "C 0 " + (bh - br * 0.45) + ", " + (br * 0.45) + " " + bh + ", " + br + " " + bh + " ";
        p += "L " + Math.max(br, lW - fw - br) + " " + bh + " ";
        p += "C " + (lW - fw - br * 0.45) + " " + bh + ", " + (lW - fw) + " " + (bh - br * 0.45) + ", " + (lW - fw) + " " + (bh - br) + " ";
        p += "L " + (lW - fw) + " " + Math.min(bh - br, fh + tb) + " ";
        p += "C " + (lW - fw) + " " + (fh * 0.45 + tb) + ", " + (lW - fw * 0.55) + " " + tb + ", " + lW + " " + tb + " ";
        p += "L " + cX + " " + tb + " ";
        p += "C " + (cX + fw * 0.55) + " " + tb + ", " + (cX + fw) + " " + (fh * 0.45 + tb) + ", " + (cX + fw) + " " + (fh + tb) + " ";
        p += "L " + (cX + fw) + " " + (cH - cr) + " ";
        p += "C " + (cX + fw) + " " + (cH - cr * 0.45) + ", " + (cX + fw + cr * 0.45) + " " + cH + ", " + (cX + fw + cr) + " " + cH + " ";
        p += "L " + (cX + cW - fw - cr) + " " + cH + " ";
        p += "C " + (cX + cW - fw - cr * 0.45) + " " + cH + ", " + (cX + cW - fw) + " " + (cH - cr * 0.45) + ", " + (cX + cW - fw) + " " + (cH - cr) + " ";
        p += "L " + (cX + cW - fw) + " " + (fh + tb) + " ";
        p += "C " + (cX + cW - fw) + " " + (fh * 0.45 + tb) + ", " + (cX + cW - fw * 0.55) + " " + tb + ", " + (cX + cW) + " " + tb + " ";
        p += "L " + rX + " " + tb + " ";
        p += "C " + (rX + fw * 0.55) + " " + tb + ", " + (rX + fw) + " " + (fh * 0.45 + tb) + ", " + (rX + fw) + " " + (fh + tb) + " ";
        p += "L " + (rX + fw) + " " + (bh - br) + " ";
        p += "C " + (rX + fw) + " " + (bh - br * 0.45) + ", " + (rX + fw + br * 0.45) + " " + bh + ", " + (rX + fw + br) + " " + bh + " ";
        p += "L " + (w - br) + " " + bh + " ";
        p += "C " + (w - br * 0.45) + " " + bh + ", " + w + " " + (bh - br * 0.45) + ", " + w + " " + (bh - br) + " ";
        p += "L " + w + " 0 Z";
        return p;
    }
    anchors { left: true; right: true; top: !bar.atBottom; bottom: bar.atBottom }
    // The compositor adds the same gap under the reserved zone; the window is a little taller for the pixel shift.
    implicitHeight: Math.max(Theme.barExtent, Theme.barVisual) + 4
    exclusiveZone: Theme.barExtent
    color: "transparent"
    WlrLayershell.namespace: "qs-bar"

    // OLED : décalage de quelques pixels toutes les 2 minutes pour éviter le marquage
    property real shiftX: 0
    property real shiftY: 0
    Timer {
        interval: 120000
        repeat: true
        running: Settings.oledOn(bar.screen?.name ?? "") && Settings.oledOption(bar.screen?.name ?? "", "pixelShift")
        onRunningChanged: if (!running) { bar.shiftX = 0; bar.shiftY = 0; }
        onTriggered: {
            bar.shiftX = Math.round(Math.random() * 6 - 3);
            bar.shiftY = Math.round(Math.random() * 2 - 1);
        }
    }

    // A full screen app covers the bar: the clicks are for the app, not for the hidden islands.
    // Read on the window itself: a maximized one leaves the bar visible.
    readonly property bool covered: Hyprland.monitorFor(bar.screen)?.activeWorkspace?.toplevels.values.some(t => t.wayland?.fullscreen ?? false) ?? false
    Region { id: noMask }
    // Hyprland hides the bar when an app goes full screen, but not one that comes later: the interface started
    // again, or a screen plugged in, while the app was already there
    Binding { target: bar.contentItem; property: "opacity"; value: bar.covered ? 0 : 1 }

    // Seuls les îlots captent la souris ; les espaces entre eux laissent passer les clics.
    // The whole bar while a tray icon is dragged: it would be let go as soon as the pointer leaves the island.
    property bool trayDragging: false
    mask: covered ? noMask : trayDragging ? null : (bar.longSurface ? singleMask : islandsMask)
    Region {
        id: singleMask
        Region { item: singleBar }
        Region { item: edgeBg }
    }
    Region {
        id: islandsMask
        Region { item: leftIsland }
        Region { item: centerIsland }
        Region { item: rightIsland }
    }

    // One surface: floating capsule (bar or single centered island), or flush bar attached to the edge
    Glass {
        id: singleBar
        visible: bar.unified || bar.pillMode
        strong: bar.pillMode
        noBorder: bar.pillMode
        x: bar.pillMode ? bar.groupedX : Theme.gap
        width: bar.pillMode ? bar.groupedWidth : bar.width - 2 * Theme.gap
        y: bar.surfaceY
        height: bar.surfaceH
        radius: height / 2
        cornerTopLeft: bar.attachedIsland ? (bar.atBottom ? radius : 0) : -1
        cornerTopRight: bar.attachedIsland ? (bar.atBottom ? radius : 0) : -1
        cornerBottomLeft: bar.attachedIsland ? (bar.atBottom ? 0 : radius) : -1
        cornerBottomRight: bar.attachedIsland ? (bar.atBottom ? 0 : radius) : -1
        transform: Translate { x: bar.shiftX; y: bar.shiftY }
    }

    // Edge: full-width bar whose rounded corners flare out to follow the screen edge
    Item {
        id: edgeBg
        visible: bar.edge
        x: 0
        y: bar.surfaceY
        width: bar.width
        height: bar.surfaceH
        transform: Translate { x: bar.shiftX; y: bar.shiftY }
        Item {
            id: edgeFlip
            width: parent.width
            height: parent.height
            transform: Scale { origin.x: edgeFlip.width / 2; origin.y: edgeFlip.height / 2; yScale: bar.atBottom ? -1 : 1 }
            Shape {
                width: edgeFlip.width
                height: edgeFlip.height
                preferredRendererType: Shape.CurveRenderer
                ShapePath {
                    fillColor: Theme.glassOn(Settings.oledOn(bar.screen?.name ?? ""), true)
                    strokeColor: "transparent"
                    strokeWidth: 0
                    PathSvg { path: bar.edgePath(bar.width, bar.surfaceH, bar.edgeFoot, bar.edgeFootW) }
                }
            }
        }
    }

    // Islands: outer edges of the left and right islands follow the screen sides like Edge
    Item {
        id: islandBgL
        visible: bar.islandsMode
        x: 0
        y: bar.surfaceY
        width: leftIsland.width
        height: bar.surfaceH
        transform: Translate { x: bar.shiftX; y: bar.shiftY }
        Item {
            width: parent.width
            height: parent.height
            transform: Scale { origin.x: width / 2; origin.y: height / 2; yScale: bar.atBottom ? -1 : 1 }
            Shape {
                width: parent.width
                height: parent.height
                preferredRendererType: Shape.CurveRenderer
                ShapePath {
                    fillColor: Theme.glassOn(Settings.oledOn(bar.screen?.name ?? ""), false)
                    strokeColor: Theme.border
                    strokeWidth: 1
                    PathSvg { path: bar.leftIslandPath(width, height, bar.edgeFoot, bar.edgeFootW, bar.islandR) }
                }
            }
        }
    }
    Item {
        id: islandBgR
        visible: bar.islandsMode
        x: bar.width - rightIsland.width
        y: bar.surfaceY
        width: rightIsland.width
        height: bar.surfaceH
        transform: Translate { x: bar.shiftX; y: bar.shiftY }
        Item {
            width: parent.width
            height: parent.height
            transform: Scale { origin.x: width / 2; origin.y: height / 2; yScale: bar.atBottom ? -1 : 1 }
            Shape {
                width: parent.width
                height: parent.height
                preferredRendererType: Shape.CurveRenderer
                ShapePath {
                    fillColor: Theme.glassOn(Settings.oledOn(bar.screen?.name ?? ""), false)
                    strokeColor: Theme.border
                    strokeWidth: 1
                    PathSvg { path: bar.rightIslandPath(width, height, bar.edgeFoot, bar.edgeFootW, bar.islandR) }
                }
            }
        }
    }

    // Convex: a clean connected surface drawn as one path over the screen edge
    Item {
        id: convexBg
        visible: bar.convex
        x: 0
        y: bar.surfaceY
        width: bar.width
        height: bar.surfaceH
        transform: Translate { x: bar.shiftX; y: bar.shiftY }
        Item {
            id: convexFlip
            width: parent.width
            height: parent.height
            transform: Scale { origin.x: convexFlip.width / 2; origin.y: convexFlip.height / 2; yScale: bar.atBottom ? -1 : 1 }
            Shape {
                width: convexFlip.width
                height: convexFlip.height
                preferredRendererType: Shape.CurveRenderer
                ShapePath {
                    fillColor: Theme.glassOn(Settings.oledOn(bar.screen?.name ?? ""), true)
                    strokeColor: "transparent"
                    strokeWidth: 0
                    PathSvg {
                        path: bar.convexPath(bar.width, bar.surfaceH,
                            leftIsland.width + bar.convexFw, centerIsland.x - bar.convexFw,
                            centerIsland.width + 2 * bar.convexFw, rightIsland.width + bar.convexFw,
                            bar.convexTb, bar.convexFw, bar.convexFh, bar.convexBr, bar.surfaceH)
                    }
                }
            }
        }
    }

    // =================================================================
    //  Îlot gauche : lanceur + workspaces avec indicateur liquide
    // =================================================================
    Glass {
        id: leftIsland
        property bool shown: true
        property bool hiddenFlag: ShellState.leftIslandHidden
        visible: shown
        onHiddenFlagChanged: {
            if (hiddenFlag) {
                leftRow.grabToImage(function(result) {
                    if (leftIsland.hiddenFlag) {
                        ShellState.leftIslandShot = result;
                        ShellState.leftIslandShotW = leftRow.width;
                        ShellState.leftIslandShotH = leftRow.height;
                        leftIsland.shown = false;
                    }
                });
            } else {
                shown = true;
                ShellState.leftIslandShot = null;
            }
        }
        bare: bar.longSurface || bar.convex || bar.islandsMode
        transform: Translate { x: bar.shiftX; y: bar.shiftY }
        x: bar.convex ? 0 : bar.edge ? bar.edgeSide : bar.islandsMode ? 0 : bar.pillMode ? bar.groupedX : Theme.gap
        y: bar.surfaceY + bar.edgeContentOffset
        height: bar.surfaceH
        width: leftRow.implicitWidth + (bar.islandsMode ? bar.islandPad + bar.islandInnerPad : bar.pillMode ? 2 * bar.groupedPad : bar.convex ? 2 * bar.convexPad : 14)
        radius: height / 2
        Behavior on width {
            enabled: Theme.animOn
            SpringAnimation { spring: 4 * Theme.sk; damping: Math.min(1, 0.32 * Theme.dk) }
        }

        Row {
            id: leftRow
            width: implicitWidth
            anchors.verticalCenter: parent.verticalCenter
            anchors.left: parent.left
            anchors.leftMargin: bar.islandsMode ? bar.islandPad : bar.pillMode ? bar.groupedPad : bar.convex ? bar.convexPad : 4       // the launcher has its own room around it, the badge has none
            spacing: 6

            BarItem {
                icon: OsInfo.osIcon
                iconColor: Theme.accentOn(QsWindow.window?.screen?.name ?? "")
                active: ShellState.launcherOpen && ShellState.launcherMode === "apps"
                onClicked: ShellState.toggleLauncher("apps")
            }

            Item {
                id: wsBox
                anchors.verticalCenter: parent.verticalCenter
                implicitWidth: wsRow.implicitWidth
                implicitHeight: cell

                readonly property int cell: Math.round(21 * Theme.ts)     // same badge as the hidden icons (Tray.qml)
                readonly property var workspaces: Hyprland.workspaces.values
                    .filter(w => w.id > 0)
                    .sort((a, b) => a.id - b.id)
                readonly property int focusedIndex: Math.max(0, workspaces.findIndex(w => w.id === Hyprland.focusedWorkspace?.id))

                // --- Goutte : les bords gauche et droit suivent la cible à des vitesses différentes,
                //     ce qui étire l'indicateur pendant le déplacement puis le laisse se rétracter.
                property real targetL: focusedIndex * (cell + wsRow.spacing)
                property real targetR: targetL + cell
                property bool goingRight: true
                onTargetLChanged: goingRight = targetL > blob.l

                Rectangle {
                    id: blob
                    property real l: wsBox.targetL
                    property real r: wsBox.targetR
                    Behavior on l { NumberAnimation { duration: wsBox.goingRight ? 420 * Theme.tk : 200 * Theme.tk; easing.type: Easing.OutCubic } }
                    Behavior on r { NumberAnimation { duration: wsBox.goingRight ? 200 * Theme.tk : 420 * Theme.tk; easing.type: Easing.OutCubic } }

                    x: l
                    width: Math.max(wsBox.cell, r - l)
                    height: wsBox.cell
                    radius: height / 2
                    color: Theme.accentOn(QsWindow.window?.screen?.name ?? "")
                }

                Row {
                    id: wsRow
                    spacing: 4

                    Repeater {
                        model: wsBox.workspaces

                        delegate: MouseArea {
                            id: ws
                            required property var modelData
                            required property int index
                            readonly property bool isFocused: index === wsBox.focusedIndex

                            width: wsBox.cell
                            height: wsBox.cell
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: Hyprland.dispatch(`hl.dsp.focus({ workspace = "${modelData.id}" })`)

                            Rectangle {
                                anchors.centerIn: parent
                                width: parent.width
                                height: parent.height
                                radius: height / 2
                                color: ws.modelData.urgent ? Theme.bad : Theme.surfaceHi
                                opacity: !ws.isFocused && (ws.containsMouse || ws.modelData.urgent) ? 1 : 0
                                Behavior on opacity { NumberAnimation { duration: Theme.med } }
                            }

                            Text {
                                anchors.centerIn: parent
                                anchors.horizontalCenterOffset: -0.75 * Theme.ts
                                text: ws.modelData.id
                                color: ws.isFocused ? Theme.accentInk : Theme.fgDim
                                font.family: Theme.font
                                font.pixelSize: Math.round(11 * Theme.ts)
                                font.weight: ws.isFocused ? Font.Bold : Font.Medium
                                Behavior on color { ColorAnimation { duration: Theme.med } }
                            }
                        }
                    }
                }
            }

            // Minimized windows in the bar (Super + X): click to restore
            Rectangle {
                visible: MinimizedState.windows.length > 0
                anchors.verticalCenter: parent.verticalCenter
                width: 1
                height: 18
                color: Theme.border
            }

            Row {
                id: minBox
                visible: MinimizedState.windows.length > 0
                anchors.verticalCenter: parent.verticalCenter
                spacing: 4

                Repeater {
                    model: MinimizedState.windows

                    delegate: MouseArea {
                        id: minWin
                        required property var modelData
                        readonly property string cls: MinimizedState.classOf(modelData)
                        readonly property string title: modelData.title ?? ""

                        width: 26
                        height: 26
                        anchors.verticalCenter: parent.verticalCenter
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: MinimizedState.restore(minWin.modelData)
                        scale: pressed ? 0.88 : containsMouse ? 1.1 : 1
                        Behavior on scale {
                            enabled: Theme.animOn
                            SpringAnimation { spring: 6 * Theme.sk; damping: Math.min(1, 0.28 * Theme.dk) }
                        }

                        Rectangle {
                            anchors.fill: parent
                            radius: height / 2
                            color: minWin.containsMouse ? Theme.surfaceHi : Theme.surface
                            border.width: 1
                            border.color: minWin.containsMouse ? Theme.borderHi : Theme.border
                            Behavior on color { ColorAnimation { duration: Theme.med } }
                        }

                        Image {
                            id: minIcon
                            anchors.centerIn: parent
                            width: 16
                            height: 16
                            source: MinimizedState.iconFor(minWin.modelData)
                            sourceSize.width: 32
                            sourceSize.height: 32
                            smooth: true
                            visible: status === Image.Ready
                        }

                        Text {
                            anchors.centerIn: parent
                            visible: minIcon.status !== Image.Ready
                            text: ((minWin.title || minWin.cls || "?").trim().charAt(0) || "?").toUpperCase()
                            color: Theme.fg
                            font.family: Theme.font
                            font.pixelSize: Theme.fontSize - 2
                            font.weight: Font.DemiBold
                        }
                    }
                }
            }
        }
    }

    // =================================================================
    //  Îlot central : horloge (+ morceau en cours)
    // =================================================================
    SystemClock {
        id: clock
        precision: Settings.data.clockSeconds ? SystemClock.Seconds : SystemClock.Minutes
    }

    // En portrait (tablette tournée), pas de place pour le titre du morceau
    readonly property bool showMedia: Settings.data.showMedia && Media.active && !Tablet.portrait

    Glass {
        id: centerIsland
        property bool shown: true
        property bool hiddenFlag: ShellState.centerIslandHidden
        visible: shown
        onHiddenFlagChanged: {
            if (hiddenFlag) {
                centerRow.grabToImage(function(result) {
                    if (centerIsland.hiddenFlag) {
                        ShellState.centerIslandShot = result;
                        ShellState.centerIslandShotW = centerRow.width;
                        ShellState.centerIslandShotH = centerRow.height;
                        centerIsland.shown = false;
                    }
                });
            } else {
                shown = true;
                ShellState.centerIslandShot = null;
            }
        }
        bare: bar.longSurface || bar.convex
        transform: Translate { x: bar.shiftX; y: bar.shiftY }
        x: bar.pillMode ? bar.groupedX + leftIsland.width + bar.groupedGap : (bar.width - width) / 2
        y: bar.surfaceY + bar.edgeContentOffset
        height: bar.surfaceH
        width: centerRow.implicitWidth + (bar.pillMode ? 2 * bar.groupedPad : 32)
        radius: height / 2
        Behavior on width {
            enabled: Theme.animOn
            SpringAnimation { spring: 4 * Theme.sk; damping: Math.min(1, 0.32 * Theme.dk) }
        }

        highlighted: ShellState.panel === "media"

        // Clic : lecteur (si lecture) ou menu Système · clic molette : lecture/pause · molette : piste suivante/précédente
        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
            onClicked: mouse => {
                if (mouse.button === Qt.MiddleButton) Media.togglePlaying();
                else if (mouse.button === Qt.RightButton) ShellState.togglePanel("system");
                else ShellState.togglePanel("media");
            }
            onWheel: wheel => {
                if (wheel.angleDelta.y === 0) { turned = 0; return; }      // the fingers left the touchpad
                if (!bar.showMedia || skipped.running) return;
                turned += wheel.angleDelta.y;
                if (Math.abs(turned) < 120) return;
                if (turned < 0) Media.next(); else Media.previous();
                turned = 0;
                skipped.restart();      // one song per move
            }
            property real turned: 0
            Timer { id: skipped; interval: 400 }
        }

        Row {
            id: centerRow
            width: implicitWidth
            anchors.centerIn: parent
            spacing: 10

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: clock.date.toLocaleString(Qt.locale(I18n.locale), (Settings.data.clock24h ? "HH:mm" : "h:mm") + (Settings.data.clockSeconds ? ":ss" : "") + (Settings.data.clock24h ? "" : " AP"))
                color: Theme.fg
                font.family: Theme.font
                font.pixelSize: Theme.fontSize + 1
                font.weight: Font.Bold
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: clock.date.toLocaleString(Qt.locale(I18n.locale), "ddd d MMM")
                color: Theme.fgDim
                font.family: Theme.font
                font.pixelSize: Theme.fontSize
            }

            // The weather outside
            Row {
                anchors.verticalCenter: parent.verticalCenter
                spacing: 6
                visible: Weather.ready
                WeatherIcon {
                    anchors.verticalCenter: parent.verticalCenter
                    width: 24
                    height: 24
                    kind: Weather.kind(Weather.now?.code ?? 0)
                    day: Weather.now?.day ?? true
                }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: Weather.degrees(Weather.now?.temperature ?? 0)
                    color: Theme.fg
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSize
                    font.weight: Font.DemiBold
                }
            }

            // Média en lecture : égaliseur animé + titre
            Row {
                id: media
                anchors.verticalCenter: parent.verticalCenter
                spacing: 8
                clip: true
                opacity: bar.showMedia ? 1 : 0
                width: bar.showMedia ? implicitWidth : 0
                visible: width > 1
                Behavior on opacity { NumberAnimation { duration: Theme.med } }
                Behavior on width {
                    enabled: Theme.animOn
                    SpringAnimation { spring: 4 * Theme.sk; damping: Math.min(1, 0.32 * Theme.dk) }
                }

                Rectangle { width: 1; height: 14; color: Theme.border; anchors.verticalCenter: parent.verticalCenter }

                // A song: its cover, or a note. A video: the icon of its app, or a play button
                Item {
                    anchors.verticalCenter: parent.verticalCenter
                    width: 24
                    height: 24

                    Image {
                        id: appImage
                        visible: Media.isVideo && status === Image.Ready
                        anchors.fill: parent
                        source: Media.isVideo ? Media.appIcon : ""
                        sourceSize: Qt.size(48, 48)
                        fillMode: Image.PreserveAspectFit
                        asynchronous: true
                    }
                    Rectangle {
                        visible: Media.isVideo && appImage.status !== Image.Ready
                        anchors.fill: parent
                        radius: width / 2
                        gradient: Gradient {
                            orientation: Gradient.Horizontal
                            GradientStop { position: 0; color: Theme.accentOn(QsWindow.window?.screen?.name ?? "") }
                            GradientStop { position: 1; color: Theme.accent2On(QsWindow.window?.screen?.name ?? "") }
                        }
                        Text {
                            anchors.centerIn: parent
                            anchors.horizontalCenterOffset: 1
                            text: "󰐊"
                            color: Theme.accentInk
                            font.family: Theme.iconFont
                            font.pixelSize: 14
                        }
                    }

                    ClippingRectangle {
                        id: albumThumb
                        visible: !Media.isVideo && Media.artUrl !== "" && artImage.status === Image.Ready
                        anchors.fill: parent
                        radius: 5
                        color: Theme.surface
                        AlbumArt {
                            id: artImage
                            anchors.fill: parent
                            artSource: Media.isVideo ? "" : Media.artUrl
                            fillMode: Image.PreserveAspectCrop
                        }
                    }

                    Text {
                        visible: !Media.isVideo && !(Media.artUrl !== "" && artImage.status === Image.Ready)
                        anchors.centerIn: parent
                        text: "󰝚"
                        color: Media.playing || Media.fallbackActive ? Theme.accentOn(QsWindow.window?.screen?.name ?? "") : Theme.fgDim
                        font.family: Theme.iconFont
                        font.pixelSize: 17
                    }
                }

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    width: Math.min(implicitWidth, 280)
                    elide: Text.ElideRight
                    text: Media.isVideo ? Media.app?.name || Media.source : Media.title      // a video: its app, a song: its title
                    color: Media.playing || Media.fallbackActive ? Theme.fg : Theme.fgDim
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSize - 1
                    Behavior on color { ColorAnimation { duration: Theme.med } }
                }
            }
        }
    }

    // =================================================================
    //  Îlot droit : tray + réseau + bluetooth + son + batterie + alimentation
    // =================================================================
    Glass {
        id: rightIsland
        opacity: rightRow.implicitWidth > 0 ? 1 : 0     // nothing left of it when every icon is hidden
        bare: bar.longSurface || bar.convex || bar.islandsMode
        transform: Translate { x: bar.shiftX; y: bar.shiftY }
        x: bar.convex ? bar.width - width : bar.edge ? bar.width - width - bar.edgeSide : bar.islandsMode ? bar.width - width : bar.pillMode ? bar.groupedX + leftIsland.width + bar.groupedGap + centerIsland.width + bar.groupedGap : bar.width - width - Theme.gap
        y: bar.surfaceY + bar.edgeContentOffset
        height: bar.surfaceH
        width: rightRow.implicitWidth + (bar.islandsMode ? bar.islandPad + bar.islandInnerPad : bar.pillMode ? 2 * bar.groupedPad : bar.convex ? 2 * bar.convexPad : 12)
        radius: height / 2
        Behavior on width {
            enabled: Theme.animOn
            SpringAnimation { spring: 4 * Theme.sk; damping: Math.min(1, 0.32 * Theme.dk) }
        }

        RightIslandContent {
            id: rightRow
            width: implicitWidth
            anchors.verticalCenter: parent.verticalCenter
            anchors.right: parent.right
            anchors.rightMargin: bar.islandsMode ? bar.islandPad : bar.pillMode ? bar.groupedPad : bar.convex ? bar.convexPad : bar.edge ? 4 : 6
            barWindow: bar
        }
    }

    // Largeurs des îlots exposées aux menus pour qu'ils grandissent depuis l'îlot cliqué
    Binding { target: ShellState; property: "barLeftWidth"; value: leftIsland.width }
    Binding { target: ShellState; property: "barLeftX"; value: leftIsland.x }
    Binding { target: ShellState; property: "barCenterWidth"; value: centerIsland.width }
    Binding { target: ShellState; property: "barCenterX"; value: centerIsland.x }
    Binding { target: ShellState; property: "barRightWidth"; value: rightIsland.width }
}
