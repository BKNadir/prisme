pragma Singleton
import QtQuick
import Quickshell

// Global animation settings and motion recipes shared by the interface and its previews.
Singleton {
    id: root
    readonly property var s: Settings.data

    // Animation mode: multipliers applied to every duration (tk) and every spring (sk, dk)
    readonly property string mode: s.animations
    readonly property bool animOn: mode !== "aucune"      // no motion at all: behaviors are disabled
    readonly property real tk: mode === "aucune" ? 0 : mode === "rapide" ? 0.6 : 1
    readonly property real sk: mode === "rapide" ? 2 : 1
    readonly property real dk: mode === "rapide" ? 2 : 1

    readonly property int fast: Math.round(140 * tk)
    readonly property int med: Math.round(260 * tk)
    readonly property int slow: Math.round(420 * tk)
    readonly property real spring: 3.6 * sk
    readonly property real damping: Math.min(1, 0.26 * dk)
    readonly property real mass: 1.0

    // ---- Notifications (NoteMotion.qml) ------------------------------------
    // Kinds made by the graphics card, in the order of shaders/note.frag
    readonly property var noteDrawn: ["burn", "pixels", "sand", "liquid", "mosaic", "laser"]

    // Where the card is: x, y; its size: sx, sy; its angles: rx, ry, rz; around ox, oy (0 to 1); how much it shows: o.
    function noteMove(how: string, w: real, a: real, s: int, far: real): var {
        switch (how) {
        case "slide":
        case "bounce": return { x: s * far * w };
        case "drop":   return { y: -90 * w, o: Math.min(1, (1 - a) * 4) };
        case "zoom":   return { sx: 1 - 0.65 * w, sy: 1 - 0.65 * w, ox: s > 0 ? 1 : 0, o: 1 - a };
        case "flip":   return { ry: s * 90 * w, ox: s > 0 ? 1 : 0, o: a > 0.97 ? 0 : 1 };
        case "unroll": return { sy: 1 - a, oy: 0 };
        case "glitch": return { x: 46 * a * Math.sin(a * 97), sx: 1 + 0.12 * a * Math.sin(a * 53), o: a > 0.92 ? 0 : Math.sin(a * 71) < -0.55 ? 0.25 : 1 };
        case "fade":   return { o: 1 - a };
        // Hung by its outer corner
        case "swing":  return { rz: -s * 75 * w, ox: s > 0 ? 1 : 0, oy: 0, o: Math.min(1, (1 - a) * 5) };
        case "roll":   return { x: s * far * w, rz: s * 220 * w };
        case "jelly":  return { sx: 1 - 0.6 * w, sy: 1 + 0.55 * w, o: Math.min(1, (1 - a) * 6) };
        case "spiral": return { rz: s * 320 * w, sx: 1 - a, sy: 1 - a };
        // An old screen: a bright line first
        case "tv":     return { sx: a > 0.5 ? 2 - 2 * a : 1, sy: a > 0.5 ? 0.05 : 1 - 1.9 * a };
        // So fast that it stretches
        case "dash":   return { x: s * far * 1.5 * w, sx: 1 + 0.7 * w, ox: s > 0 ? 1 : 0 };
        case "fold":   return { rx: -95 * w, oy: 0, o: a > 0.97 ? 0 : 1 };
        // Only the kinds that stay in place fade: the others would look like they do not move.
        default:       return { o: a > 0.995 ? 0 : 1 };
        }
    }
    function noteLeaving(how: string): real {
        return noteDrawn.includes(how) ? slow * 1.2 : med;
    }
    function noteComeFactor(how: string, shaded: bool): real {
        return ({ bounce: 2.2, drop: 1.8, flip: 1.5, zoom: 1.1, glitch: 1.2, swing: 3, roll: 1.5, jelly: 2.4,
            spiral: 1.5, tv: 1.1, dash: 1.3, fold: 1.6 })[how] ?? (shaded ? 2 : 1);
    }
    function noteComeEasing(how: string, shaded: bool): var {
        return ({ bounce: Easing.OutElastic, drop: Easing.OutBounce, flip: Easing.OutBack, zoom: Easing.OutBack, glitch: Easing.Linear,
            swing: Easing.OutElastic, jelly: Easing.OutElastic, tv: Easing.InOutQuad, dash: Easing.OutBack, fold: Easing.OutBack })[how]
            ?? (shaded ? Easing.InOutSine : Easing.OutCubic);
    }
    function noteComePeriod(how: string): real {
        return how === "swing" || how === "jelly" ? 0.38 : 0.55;
    }

    // ---- Window open/close previews (WinAnimPreview.qml, SettingsPanel.qml) --
    readonly property var windowKinds: ["popin", "zoom", "fade", "slide", "gnome", "none"]
    readonly property int windowOpenDelay: 160
    readonly property int windowOpenHold: 900
    readonly property int windowCyclePause: 700

    function windowSpec(kind: string, opening: bool): var {
        if (kind === "slide") {
            return opening
                ? { dur: 430, sx: [1, 1], se: Easing.Linear, sy: [1, 1], sye: Easing.Linear, op: [0, 1], oe: Easing.OutCubic, x: [0, 0], y: [88, 0], ye: Easing.OutCubic }
                : { dur: 300, sx: [1, 1], se: Easing.Linear, sy: [1, 1], sye: Easing.Linear, op: [1, 0], oe: Easing.InCubic, x: [0, 0], y: [0, 88], ye: Easing.InCubic };
        }
        if (kind === "gnome") {
            // Hyprland's gnomed style unfolds the window vertically from its centre, with a fade
            return opening
                ? { dur: 460, sx: [1, 1], se: Easing.Linear, sy: [0, 1], sye: Easing.OutCubic, op: [0, 1], oe: Easing.OutCubic, x: [0, 0], y: [0, 0], ye: Easing.Linear }
                : { dur: 320, sx: [1, 1], se: Easing.Linear, sy: [1, 0], sye: Easing.InCubic, op: [1, 0], oe: Easing.InCubic, x: [0, 0], y: [0, 0], ye: Easing.Linear };
        }
        if (kind === "fade") {
            // popin 100%: no size change, only the alpha fade
            return opening
                ? { dur: 360, sx: [1, 1], se: Easing.Linear, sy: [1, 1], sye: Easing.Linear, op: [0, 1], oe: Easing.OutCubic, x: [0, 0], y: [0, 0], ye: Easing.Linear }
                : { dur: 260, sx: [1, 1], se: Easing.Linear, sy: [1, 1], sye: Easing.Linear, op: [1, 0], oe: Easing.InCubic, x: [0, 0], y: [0, 0], ye: Easing.Linear };
        }
        if (kind === "zoom") {
            // popin 55/65%: stronger zoom than Pop, without the overshoot
            return opening
                ? { dur: 420, sx: [0.55, 1], se: Easing.OutCubic, sy: [0.55, 1], sye: Easing.OutCubic, op: [0, 1], oe: Easing.OutCubic, x: [0, 0], y: [0, 0], ye: Easing.Linear }
                : { dur: 280, sx: [1, 0.65], se: Easing.InCubic, sy: [1, 0.65], sye: Easing.InCubic, op: [1, 0], oe: Easing.InCubic, x: [0, 0], y: [0, 0], ye: Easing.Linear };
        }
        if (kind === "none") {
            return opening
                ? { dur: 0, sx: [1, 1], se: Easing.Linear, sy: [1, 1], sye: Easing.Linear, op: [1, 1], oe: Easing.Linear, x: [0, 0], y: [0, 0], ye: Easing.Linear }
                : { dur: 0, sx: [1, 1], se: Easing.Linear, sy: [1, 1], sye: Easing.Linear, op: [0, 0], oe: Easing.Linear, x: [0, 0], y: [0, 0], ye: Easing.Linear };
        }
        // Pop: popin 80/85% with a springy overshoot on the way in
        return opening
            ? { dur: 520, sx: [0.8, 1], se: Easing.OutBack, sy: [0.8, 1], sye: Easing.OutBack, op: [0, 1], oe: Easing.OutCubic, x: [0, 0], y: [0, 0], ye: Easing.Linear }
            : { dur: 300, sx: [1, 0.85], se: Easing.InCubic, sy: [1, 0.85], sye: Easing.InCubic, op: [1, 0], oe: Easing.InCubic, x: [0, 0], y: [0, 0], ye: Easing.Linear };
    }
}
