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
    readonly property var drawn: ["burn", "pixels", "sand", "liquid", "mosaic", "laser"]
    readonly property bool shaded: drawn.includes(how) && away > 0
    readonly property real margin: 36
    readonly property rect around: Qt.rect(-margin, -margin, (card?.width ?? 0) + 2 * margin, (card?.height ?? 0) + 2 * margin)
    readonly property int leaving: drawn.includes(how) ? Theme.slow * 1.2 : Theme.med

    // Where the card is: x, y; its size: sx, sy; its angles: rx, ry, rz; around ox, oy (0 to 1); how much it shows: o.
    // Only the kinds that stay in place fade: the others would look like they do not move.
    readonly property var now: Object.assign({ x: 0, y: 0, sx: 1, sy: 1, rx: 0, ry: 0, rz: 0, ox: 0.5, oy: 0.5, o: 1 },
                                             away === 0 ? {} : (moves[how] ?? (() => ({ o: a > 0.995 ? 0 : 1 })))(away, a, side))
    readonly property var moves: ({
        slide: (w, a, s) => ({ x: s * far * w }),
        bounce: (w, a, s) => ({ x: s * far * w }),
        drop: (w, a) => ({ y: -90 * w, o: Math.min(1, (1 - a) * 4) }),
        zoom: (w, a, s) => ({ sx: 1 - 0.65 * w, sy: 1 - 0.65 * w, ox: s > 0 ? 1 : 0, o: 1 - a }),
        flip: (w, a, s) => ({ ry: s * 90 * w, ox: s > 0 ? 1 : 0, o: a > 0.97 ? 0 : 1 }),
        unroll: (w, a) => ({ sy: 1 - a, oy: 0 }),
        glitch: (w, a) => ({ x: 46 * a * Math.sin(a * 97), sx: 1 + 0.12 * a * Math.sin(a * 53), o: a > 0.92 ? 0 : Math.sin(a * 71) < -0.55 ? 0.25 : 1 }),
        fade: (w, a) => ({ o: 1 - a }),
        // Hung by its outer corner
        swing: (w, a, s) => ({ rz: -s * 75 * w, ox: s > 0 ? 1 : 0, oy: 0, o: Math.min(1, (1 - a) * 5) }),
        roll: (w, a, s) => ({ x: s * far * w, rz: s * 220 * w }),
        jelly: (w, a) => ({ sx: 1 - 0.6 * w, sy: 1 + 0.55 * w, o: Math.min(1, (1 - a) * 6) }),
        spiral: (w, a, s) => ({ rz: s * 320 * w, sx: 1 - a, sy: 1 - a }),
        // An old screen: a bright line first
        tv: (w, a) => ({ sx: a > 0.5 ? 2 - 2 * a : 1, sy: a > 0.5 ? 0.05 : 1 - 1.9 * a }),
        // So fast that it stretches
        dash: (w, a, s) => ({ x: s * far * 1.5 * w, sx: 1 + 0.7 * w, ox: s > 0 ? 1 : 0 }),
        fold: (w, a) => ({ rx: -95 * w, oy: 0, o: a > 0.97 ? 0 : 1 })
    })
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
        duration: Theme.slow * ({ bounce: 2.2, drop: 1.8, flip: 1.5, zoom: 1.1, glitch: 1.2, swing: 3, roll: 1.5, jelly: 2.4,
            spiral: 1.5, tv: 1.1, dash: 1.3, fold: 1.6 }[root.how] ?? (root.shaded ? 2 : 1))
        easing.type: ({ bounce: Easing.OutElastic, drop: Easing.OutBounce, flip: Easing.OutBack, zoom: Easing.OutBack, glitch: Easing.Linear,
            swing: Easing.OutElastic, jelly: Easing.OutElastic, tv: Easing.InOutQuad, dash: Easing.OutBack, fold: Easing.OutBack })[root.how]
            ?? (root.shaded ? Easing.InOutSine : Easing.OutCubic)
        easing.amplitude: 1
        easing.period: root.how === "swing" || root.how === "jelly" ? 0.38 : 0.55
        easing.overshoot: 1.6
    }
    NumberAnimation { id: going; target: root; property: "away"; to: 1; duration: root.leaving; easing.type: root.shaded ? Easing.InOutSine : Easing.InCubic }
}
