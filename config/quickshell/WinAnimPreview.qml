import QtQuick
import Quickshell

// Small live preview of the window opening and closing animations, shown in Settings.
Item {
    id: root
    property string openKind: "popin"
    property string closeKind: "popin"
    property bool active: true
    readonly property string screen: QsWindow.window?.screen?.name ?? ""
    readonly property int openHold: Animations.windowOpenHold
    readonly property int cyclePause: Animations.windowCyclePause
    property bool ready: false
    property var done: null

    implicitHeight: 148
    clip: true

    Rectangle {
        id: stage
        anchors.fill: parent
        radius: Theme.radius
        color: Theme.surface
        border.width: 1
        border.color: Theme.border
        clip: true

        Rectangle {
            anchors.fill: parent
            radius: parent.radius
            gradient: Gradient {
                GradientStop { position: 0; color: Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.18) }
                GradientStop { position: 1; color: Qt.rgba(Theme.accent2.r, Theme.accent2.g, Theme.accent2.b, 0.12) }
            }
        }

        Item {
            id: holder
            anchors.centerIn: parent
            width: 184
            height: 104
            opacity: 0
            transform: [
                Scale { id: scale; origin.x: holder.width / 2; origin.y: holder.height / 2; xScale: 1; yScale: 1 },
                Translate { id: slide; x: 0; y: 0 }
            ]

            Rectangle {
                anchors.fill: parent
                radius: Theme.radius
                color: Theme.glassStrong
                border.width: 1
                border.color: Theme.accentLineOn(root.screen)
            }
            Rectangle { x: 14; y: 12; width: 9; height: 9; radius: 4.5; color: Theme.accentOn(root.screen) }
            Rectangle { x: 29; y: 12; width: 9; height: 9; radius: 4.5; color: Theme.accent2On(root.screen) }
            Rectangle { x: 44; y: 12; width: 9; height: 9; radius: 4.5; color: Theme.fgDim; opacity: 0.55 }
            Rectangle { x: 14; y: 34; width: parent.width * 0.42; height: 8; radius: 4; color: Theme.fg; opacity: 0.85 }
            Rectangle { x: 14; y: 50; width: parent.width * 0.68; height: 5; radius: 2.5; color: Theme.fgDim; opacity: 0.55 }
            Rectangle { x: 14; y: 62; width: parent.width * 0.56; height: 5; radius: 2.5; color: Theme.fgDim; opacity: 0.4 }
            Rectangle { x: 14; y: 78; width: parent.width - 28; height: 14; radius: 7; color: Theme.surfaceHi; opacity: 0.8 }
        }
    }

    function setState(sx: real, sy: real, opacity: real, x: real, y: real): void {
        scale.xScale = sx;
        scale.yScale = sy;
        holder.opacity = opacity;
        slide.x = x;
        slide.y = y;
    }

    function runStyle(kind: string, opening: bool, next): void {
        root.done = null;
        anim.stop();
        const sp = Animations.windowSpec(kind, opening);
        setState(sp.sx[0], sp.sy[0], sp.op[0], sp.x[0], sp.y[0]);
        if (sp.dur <= 0) {
            setState(sp.sx[1], sp.sy[1], sp.op[1], sp.x[1], sp.y[1]);
            next();
            return;
        }
        root.done = next;
        sxAnim.from = sp.sx[0]; sxAnim.to = sp.sx[1]; sxAnim.duration = sp.dur;
        sxAnim.easing.type = sp.se; sxAnim.easing.overshoot = 1.35;
        syAnim.from = sp.sy[0]; syAnim.to = sp.sy[1]; syAnim.duration = sp.dur;
        syAnim.easing.type = sp.sye; syAnim.easing.overshoot = 1.35;
        opAnim.from = sp.op[0]; opAnim.to = sp.op[1]; opAnim.duration = sp.dur; opAnim.easing.type = sp.oe;
        xAnim.from = sp.x[0]; xAnim.to = sp.x[1]; xAnim.duration = sp.dur; xAnim.easing.type = sp.ye;
        yAnim.from = sp.y[0]; yAnim.to = sp.y[1]; yAnim.duration = sp.dur; yAnim.easing.type = sp.ye;
        anim.restart();
    }

    function showStatic(): void {
        stopAll();
        setState(1, 1, root.active ? 1 : 0.55, 0, 0);
    }

    function stopAll(): void {
        root.done = null;
        anim.stop();
        openWait.stop();
        hold.stop();
        closeWait.stop();
    }

    function play(): void {
        stopAll();
        if (!root.active) { showStatic(); return; }
        setState(0.8, 0.8, 0, 0, 0);
        openWait.restart();
    }

    ParallelAnimation {
        id: anim
        PropertyAnimation { id: sxAnim; target: scale; property: "xScale" }
        PropertyAnimation { id: syAnim; target: scale; property: "yScale" }
        PropertyAnimation { id: opAnim; target: holder; property: "opacity" }
        PropertyAnimation { id: xAnim; target: slide; property: "x" }
        PropertyAnimation { id: yAnim; target: slide; property: "y" }
        onFinished: {
            const f = root.done;
            root.done = null;
            if (f) f();
        }
    }
    Timer { id: openWait; interval: Animations.windowOpenDelay; onTriggered: root.runStyle(root.openKind, true, () => hold.restart()) }
    Timer { id: hold; interval: root.openHold; onTriggered: root.runStyle(root.closeKind, false, () => closeWait.restart()) }
    Timer { id: closeWait; interval: root.cyclePause; onTriggered: root.play() }

    onOpenKindChanged: if (ready) play()
    onCloseKindChanged: if (ready) play()
    onActiveChanged: { if (!ready) return; if (active) play(); else showStatic(); }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: root.play()
    }
    Component.onCompleted: { ready = true; play(); }
}
