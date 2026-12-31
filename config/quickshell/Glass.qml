import QtQuick
import QtQuick.Shapes
import Quickshell

// Surface de l'interface : verre translucide par défaut, ou l'un des styles choisis
// dans Réglages → Apparence (mat, néon, rétro, minimal, aurore).
Rectangle {
    id: root

    property bool strong: false
    property bool highlighted: false
    // Fills a window of the compositor, which already draws its outline and rounds its corners.
    property bool framed: false
    property bool bare: false           // no background or border: drawn by a parent bar
    property bool noBorder: false       // no outline (bar surfaces attached to the edge)
    // Optional per-corner radii (-1 keeps the common radius)
    property real cornerTopLeft: -1
    property real cornerTopRight: -1
    property real cornerBottomRight: -1
    property real cornerBottomLeft: -1
    readonly property real rTL: cornerTopLeft >= 0 ? cornerTopLeft : radius
    readonly property real rTR: cornerTopRight >= 0 ? cornerTopRight : radius
    readonly property real rBR: cornerBottomRight >= 0 ? cornerBottomRight : radius
    readonly property real rBL: cornerBottomLeft >= 0 ? cornerBottomLeft : radius
    // Optional outward (concave) corners for islands attached to a screen edge
    property bool flareTopLeft: false
    property bool flareTopRight: false
    property bool flareBottomLeft: false
    property bool flareBottomRight: false
    property real flareRadius: 0
    readonly property bool flared: flareRadius > 0 && (flareTopLeft || flareTopRight || flareBottomLeft || flareBottomRight)
    property string styleOverride: ""     // preview cards in the settings

    readonly property string screenName: QsWindow.window?.screen?.name ?? ""
    readonly property bool black: screenName === "" ? Theme.oled : Settings.oledOn(screenName)
    readonly property string style: styleOverride !== "" ? styleOverride : (Settings.data.windowStyle ?? "glass")
    readonly property color accent: Theme.accentOn(screenName)
    readonly property color accent2: Theme.accent2On(screenName)
    readonly property real baseAlpha: (Settings.data.transparency ?? 0.58) + (strong ? 0.22 : 0)

    radius: framed ? 0 : (style === "retro" ? Math.min(6, Theme.radiusLg) : Theme.radiusLg)
    topLeftRadius: rTL
    topRightRadius: rTR
    bottomLeftRadius: rBL
    bottomRightRadius: rBR
    readonly property color surfaceColor: {
        if (root.bare) return "transparent";
        if (black) return "#000000";
        switch (style) {
            case "solid":   return Theme.tinted(Math.min(0.97, baseAlpha + 0.34));
            case "neon":    return Theme.tinted(Math.min(0.92, baseAlpha + 0.25));
            case "retro":   return Theme.tinted(Math.min(0.98, baseAlpha + 0.36));
            case "minimal": return Theme.tinted(Math.max(0.30, baseAlpha - 0.12));
            case "aurora":  return Theme.tinted(Math.min(0.90, baseAlpha + 0.08));
            default:        return Theme.glassOn(black, strong);
        }
    }
    color: root.flared ? "transparent" : root.surfaceColor
    readonly property real edgeWidth: root.bare || root.noBorder || framed ? 0 : (style === "retro" ? 2 : style === "neon" ? 1.5 : 1)
    readonly property color edgeColor: {
        if (highlighted) return Theme.borderHi;
        switch (style) {
            case "neon":    return Qt.rgba(accent.r, accent.g, accent.b, 0.85);
            case "retro":   return Qt.rgba(accent.r, accent.g, accent.b, 0.88);
            case "minimal": return Qt.rgba(accent.r, accent.g, accent.b, 0.45);
            case "aurora":  return Qt.rgba(accent.r, accent.g, accent.b, 0.42);
            default:        return Theme.border;
        }
    }
    border.width: edgeWidth
    border.color: root.flared ? "transparent" : edgeColor
    Behavior on border.color { ColorAnimation { duration: Animations.med } }

    // Outward-rounded silhouette used by islands attached to a screen edge
    function silhouettePath(): string {
        const F = root.flareRadius, W = root.width, H = root.height;
        const rtl = root.rTL, rtr = root.rTR, rbr = root.rBR, rbl = root.rBL;
        const k = 0.55228475;
        const rq = r => r - k * r;
        const fq = F - k * F;
        const px = v => (v + F).toFixed(2);
        const py = v => (v + F).toFixed(2);
        let d = "";
        if (root.flareTopLeft) d += "M " + px(-F) + " " + py(0) + " ";
        else if (rtl > 0) d += "M " + px(rtl) + " " + py(0) + " ";
        else d += "M " + px(0) + " " + py(0) + " ";
        if (root.flareTopRight) {
            d += "L " + px(W + F) + " " + py(0) + " C " + px(W + fq) + " " + py(0) + " " + px(W) + " " + py(fq) + " " + px(W) + " " + py(F) + " ";
        } else if (rtr > 0) {
            d += "L " + px(W - rtr) + " " + py(0) + " C " + px(W - rq(rtr)) + " " + py(0) + " " + px(W) + " " + py(rq(rtr)) + " " + px(W) + " " + py(rtr) + " ";
        } else {
            d += "L " + px(W) + " " + py(0) + " ";
        }
        if (root.flareBottomRight) {
            d += "L " + px(W) + " " + py(H - F) + " C " + px(W) + " " + py(H - fq) + " " + px(W + fq) + " " + py(H) + " " + px(W + F) + " " + py(H) + " ";
        } else if (rbr > 0) {
            d += "L " + px(W) + " " + py(H - rbr) + " C " + px(W) + " " + py(H - rq(rbr)) + " " + px(W - rq(rbr)) + " " + py(H) + " " + px(W - rbr) + " " + py(H) + " ";
        } else {
            d += "L " + px(W) + " " + py(H) + " ";
        }
        if (root.flareBottomLeft) {
            d += "L " + px(-F) + " " + py(H) + " C " + px(-fq) + " " + py(H) + " " + px(0) + " " + py(H - fq) + " " + px(0) + " " + py(H - F) + " ";
        } else if (rbl > 0) {
            d += "L " + px(rbl) + " " + py(H) + " C " + px(rq(rbl)) + " " + py(H) + " " + px(0) + " " + py(H - rq(rbl)) + " " + px(0) + " " + py(H - rbl) + " ";
        } else {
            d += "L " + px(0) + " " + py(H) + " ";
        }
        if (root.flareTopLeft) {
            d += "L " + px(0) + " " + py(F) + " C " + px(0) + " " + py(fq) + " " + px(-fq) + " " + py(0) + " " + px(-F) + " " + py(0) + " ";
        } else if (rtl > 0) {
            d += "L " + px(0) + " " + py(rtl) + " C " + px(0) + " " + py(rq(rtl)) + " " + px(rq(rtl)) + " " + py(0) + " " + px(rtl) + " " + py(0) + " ";
        } else {
            d += "L " + px(0) + " " + py(0) + " ";
        }
        return d + "Z";
    }

    // Fill the full flared silhouette once (the root is transparent when flared)
    Shape {
        x: -root.flareRadius
        y: -root.flareRadius
        width: root.width + 2 * root.flareRadius
        height: root.height + 2 * root.flareRadius
        visible: root.flared && !root.bare
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            fillColor: root.surfaceColor
            strokeColor: "transparent"
            strokeWidth: 0
            PathSvg { path: root.silhouettePath() }
        }
    }

    // Aurore : voile dégradé aux deux couleurs d'accent
    Rectangle {
        anchors.fill: parent
        topLeftRadius: root.rTL
        topRightRadius: root.rTR
        bottomLeftRadius: root.rBL
        bottomRightRadius: root.rBR
        visible: !root.bare && !root.flared && root.style === "aurora" && !root.black
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0.0; color: Qt.rgba(root.accent.r, root.accent.g, root.accent.b, 0.22) }
            GradientStop { position: 1.0; color: Qt.rgba(root.accent2.r, root.accent2.g, root.accent2.b, 0.16) }
        }
    }


    // Same aurora veil, clipped to the flared silhouette
    Shape {
        x: -root.flareRadius
        y: -root.flareRadius
        width: root.width + 2 * root.flareRadius
        height: root.height + 2 * root.flareRadius
        visible: root.flared && !root.bare && root.style === "aurora" && !root.black
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeWidth: 0
            fillGradient: LinearGradient {
                x1: root.flareRadius
                y1: 0
                x2: root.width + root.flareRadius
                y2: 0
                GradientStop { position: 0.0; color: Qt.rgba(root.accent.r, root.accent.g, root.accent.b, 0.22) }
                GradientStop { position: 1.0; color: Qt.rgba(root.accent2.r, root.accent2.g, root.accent2.b, 0.16) }
            }
            PathSvg { path: root.silhouettePath() }
        }
    }

    // Néon et rétro : second filet intérieur
    Rectangle {
        anchors.fill: parent
        anchors.margins: root.style === "retro" ? 4 : 3
        readonly property real inset: root.style === "retro" ? 4 : 3
        topLeftRadius: Math.max(0, root.rTL - inset)
        topRightRadius: Math.max(0, root.rTR - inset)
        bottomLeftRadius: Math.max(0, root.rBL - inset)
        bottomRightRadius: Math.max(0, root.rBR - inset)
        color: "transparent"
        visible: !root.bare && !root.noBorder && !root.flared && (root.style === "neon" || root.style === "retro")
        border.width: 1
        border.color: root.style === "retro"
            ? Qt.rgba(root.accent2.r, root.accent2.g, root.accent2.b, 0.55)
            : Qt.rgba(root.accent.r, root.accent.g, root.accent.b, 0.28)
    }

    // Reflet : dégradé très léger sur le haut de la surface (verre, néon, aurore)
    Rectangle {
        anchors.fill: parent
        anchors.margins: root.border.width
        topLeftRadius: Math.max(0, root.rTL - 1)
        topRightRadius: Math.max(0, root.rTR - 1)
        bottomLeftRadius: Math.max(0, root.rBL - 1)
        bottomRightRadius: Math.max(0, root.rBR - 1)
        visible: !root.bare && !root.flared && root.style !== "solid" && root.style !== "retro" && root.style !== "minimal"
        gradient: Gradient {
            GradientStop {
                position: 0.0
                color: root.black ? "transparent"
                    : root.style === "neon" ? Qt.rgba(root.accent.r, root.accent.g, root.accent.b, 0.14)
                    : root.style === "aurora" ? Qt.rgba(1, 1, 1, 0.10)
                    : Qt.rgba(1, 1, 1, 0.07)
            }
            GradientStop { position: 0.35; color: "transparent" }
        }
    }


    // Same top sheen, clipped to the flared silhouette
    Shape {
        x: -root.flareRadius
        y: -root.flareRadius
        width: root.width + 2 * root.flareRadius
        height: root.height + 2 * root.flareRadius
        visible: root.flared && !root.bare && root.style !== "solid" && root.style !== "retro" && root.style !== "minimal"
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeWidth: 0
            fillGradient: LinearGradient {
                x1: 0
                y1: root.flareRadius + root.edgeWidth
                x2: 0
                y2: root.flareRadius + root.height - root.edgeWidth
                GradientStop {
                    position: 0.0
                    color: root.black ? "transparent"
                        : root.style === "neon" ? Qt.rgba(root.accent.r, root.accent.g, root.accent.b, 0.14)
                        : root.style === "aurora" ? Qt.rgba(1, 1, 1, 0.10)
                        : Qt.rgba(1, 1, 1, 0.07)
                }
                GradientStop { position: 0.35; color: "transparent" }
            }
            PathSvg { path: root.silhouettePath() }
        }
    }

    // Border following the flared silhouette instead of the rectangular body
    Shape {
        x: -root.flareRadius
        y: -root.flareRadius
        width: root.width + 2 * root.flareRadius
        height: root.height + 2 * root.flareRadius
        visible: root.flared && root.edgeWidth > 0
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            fillColor: "transparent"
            strokeColor: root.edgeColor
            strokeWidth: root.edgeWidth
            PathSvg { path: root.silhouettePath() }
        }
    }
}
