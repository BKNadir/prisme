import QtQuick

// How a notification comes and goes: `away` goes from 1 (not there) to 0 (in place), and `parts` turns it into a movement.
Item {
    id: root
    property Item card: null
    property int side: 1
    property string kind: Notes.motion
    property real away: 0
    property real push: 0              // dragged this far
    property bool waiting: false       // about to come: not to be seen yet
    readonly property bool still: !coming.running && !waiting
    readonly property real far: (card?.width ?? 0) + 40
    readonly property real a: Math.max(0, Math.min(1, away))
    // "random": another one each time
    property string drawnLot: "slide"
    readonly property string how: kind === "random" ? drawnLot : kind
    function draw(): void {
        const all = Notes.motions.filter(k => k !== "random" && k !== drawnLot);
        if (kind === "random") drawnLot = all[Math.floor(Math.random() * all.length)];
    }
    // Those made by the graphics card, in the order of shaders/note.frag
    readonly property var drawn: Animations.noteDrawn
    readonly property bool shaded: drawn.includes(how) && away > 0
    readonly property real margin: 36
    readonly property rect around: Qt.rect(-margin, -margin, (card?.width ?? 0) + 2 * margin, (card?.height ?? 0) + 2 * margin)
    readonly property int leaving: Animations.noteLeaving(how)

    // Where the card is: x, y; its size: sx, sy; its angles: rx, ry, rz; around ox, oy (0 to 1); how much it shows: o.
    // Only the kinds that stay in place fade: the others would look like they do not move.
    readonly property var now: Object.assign({ x: 0, y: 0, sx: 1, sy: 1, rx: 0, ry: 0, rz: 0, ox: 0.5, oy: 0.5, o: 1 },
                                             away === 0 ? {} : Animations.noteMove(how, away, a, side, far))
    readonly property real shown: waiting ? 0 : now.o
    readonly property real middleX: (card?.width ?? 0) * now.ox
    readonly property real middleY: (card?.height ?? 0) * now.oy
    readonly property list<QtObject> parts: [
        Scale { origin.x: root.middleX; origin.y: root.middleY; xScale: root.now.sx; yScale: root.now.sy },
        Rotation { origin.x: root.middleX; origin.y: root.middleY; axis { x: 1; y: 0; z: 0 } angle: root.now.rx },
        Rotation { origin.x: root.middleX; origin.y: root.middleY; axis { x: 0; y: 1; z: 0 } angle: root.now.ry },
        Rotation { origin.x: root.middleX; origin.y: root.middleY; angle: root.now.rz },
        Translate { x: root.push + root.now.x; y: root.now.y }
    ]

    function come(): void {
        going.stop();
        draw();
        push = 0;
        away = 1;
        waiting = true;
        ready.restart();
    }
    function go(): void {
        ready.stop();
        coming.stop();
        if (away === 0) draw();
        waiting = false;
        going.start();
    }
    function stop(): void {
        if (waiting) return;
        coming.stop();
        away = 0;
    }
    // The window has to be on the screen first, or the beginning of the movement is not seen
    Timer { id: ready; interval: 90; onTriggered: { root.waiting = false; coming.restart(); } }
    NumberAnimation {
        id: coming
        target: root; property: "away"; to: 0
        duration: Animations.slow * Animations.noteComeFactor(root.how, root.shaded)
        easing.type: Animations.noteComeEasing(root.how, root.shaded)
        easing.amplitude: 1
        easing.period: Animations.noteComePeriod(root.how)
        easing.overshoot: 1.6
    }
    NumberAnimation { id: going; target: root; property: "away"; to: 1; duration: root.leaving; easing.type: root.shaded ? Easing.InOutSine : Easing.InCubic }
}
