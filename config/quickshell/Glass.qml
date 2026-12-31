import QtQuick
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
    color: {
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
    border.width: root.bare || root.noBorder || framed ? 0 : (style === "retro" ? 2 : style === "neon" ? 1.5 : 1)
    border.color: {
        if (highlighted) return Theme.borderHi;
        switch (style) {
            case "neon":    return Qt.rgba(accent.r, accent.g, accent.b, 0.85);
            case "retro":   return Qt.rgba(accent.r, accent.g, accent.b, 0.88);
            case "minimal": return Qt.rgba(accent.r, accent.g, accent.b, 0.45);
            case "aurora":  return Qt.rgba(accent.r, accent.g, accent.b, 0.42);
            default:        return Theme.border;
        }
    }
    Behavior on border.color { ColorAnimation { duration: Animations.med } }

    // Aurore : voile dégradé aux deux couleurs d'accent
    Rectangle {
        anchors.fill: parent
        topLeftRadius: root.rTL
        topRightRadius: root.rTR
        bottomLeftRadius: root.rBL
        bottomRightRadius: root.rBR
        visible: !root.bare && root.style === "aurora" && !root.black
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0.0; color: Qt.rgba(root.accent.r, root.accent.g, root.accent.b, 0.22) }
            GradientStop { position: 1.0; color: Qt.rgba(root.accent2.r, root.accent2.g, root.accent2.b, 0.16) }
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
        visible: !root.bare && !root.noBorder && (root.style === "neon" || root.style === "retro")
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
        visible: !root.bare && root.style !== "solid" && root.style !== "retro" && root.style !== "minimal"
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
}
