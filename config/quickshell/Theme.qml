pragma Singleton
import QtQuick
import Quickshell

// Palette « verre liquide », typographie et constantes d'animation.
// Tout dérive des Réglages (Settings) : changer un réglage met à jour l'interface en direct.
// Le flou/réfraction derrière les surfaces est fait par Hyprland (layer rules dans hyprland.lua).
Singleton {
    readonly property var s: Settings.data
    readonly property bool oled: Settings.anyOled
    readonly property bool barBottom: s.barPosition === "bottom"
    readonly property string barMode: s.barMode ?? "islands"
    readonly property bool barUnified: barMode === "unified"
    readonly property bool barEdge: barMode === "edge"
    readonly property bool barConvex: barMode === "convex"
    readonly property bool barGrouped: barMode === "island"
    readonly property bool barIslandAttached: barMode === "island_attached"
    readonly property bool barPill: barGrouped || barIslandAttached
    readonly property bool barFlush: barEdge || barConvex || barIslandAttached
    readonly property var pair: Settings.accentPair
    // On an OLED screen the accent loses its color: grey, as on a black surface.
    function accentOn(screenName: string): color { return pairOn(screenName)[0] }
    function accent2On(screenName: string): color { return pairOn(screenName)[1] }
    function pairOn(screenName: string): var {
        const p = pair;
        // On an OLED screen the accent is pure white (no colour, maximum brightness)
        return screenName !== "" && Settings.oledOn(screenName) ? ["#ffffff", "#ffffff"] : p;
    }
    function accentSoftOn(screenName: string): color {
        const c = accentOn(screenName);
        return Qt.rgba(c.r, c.g, c.b, 0.18);
    }
    function accentLineOn(screenName: string): color {
        const c = accentOn(screenName);
        return Qt.rgba(c.r, c.g, c.b, 0.40);
    }

    // Surface color: dark glass tinted with the theme's accent colors (or black on OLED screens)
    function tinted(alpha: real): color {
        const c1 = Qt.color(pair[0]), c2 = Qt.color(pair[1]);
        const r = 0.035 + 0.14 * c1.r + 0.08 * c2.r;
        const g = 0.038 + 0.14 * c1.g + 0.08 * c2.g;
        const b = 0.060 + 0.14 * c1.b + 0.08 * c2.b;
        return Qt.rgba(Math.min(1, r), Math.min(1, g), Math.min(1, b), alpha);
    }
    // Surfaces : verre teinté par le thème, ou noir pur opaque en mode OLED
    readonly property color glass:       oled ? "#000000" : tinted(s.transparency)
    readonly property color glassStrong: oled ? "#000000" : tinted(Math.min(0.95, s.transparency + 0.22))
    readonly property color bg:          glassStrong
    // For a surface that knows its screen: black there or glass
    function glassOn(black: bool, strong: bool): color {
        return black ? "#000000" : strong ? tinted(Math.min(0.95, s.transparency + 0.22)) : tinted(s.transparency);
    }
    readonly property color surface:     Qt.rgba(1, 1, 1, oled ? 0.07 : 0.055)
    readonly property color surfaceHi:   Qt.rgba(1, 1, 1, oled ? 0.13 : 0.12)
    readonly property color border:      Qt.rgba(1, 1, 1, oled ? 0.12 : 0.09)
    readonly property color borderHi:    Qt.rgba(1, 1, 1, 0.22)
    readonly property color sheen:       oled ? "transparent" : Qt.rgba(1, 1, 1, 0.07)

    // Texte et accents
    readonly property color fg:       oled ? "#d8dcea" : "#eceffa"
    readonly property color fgDim:    Qt.rgba(0.85, 0.88, 0.98, 0.55)
    readonly property color accent:   pair[0]
    readonly property color accent2:  pair[1]
    readonly property color accentSoft: Qt.rgba(accent.r, accent.g, accent.b, 0.18)
    readonly property color accentLine: Qt.rgba(accent.r, accent.g, accent.b, 0.40)
    readonly property color accentInk: "#10121c"
    readonly property color good:     "#a6e3a1"
    readonly property color warn:     "#f9d88b"
    readonly property color bad:      "#ff8fa3"

    readonly property string font:     (s.uiFont && s.uiFont !== "") ? s.uiFont : "Fira Sans"
    readonly property string iconFont: (s.iconFont && s.iconFont !== "") ? s.iconFont : "FiraCode Nerd Font"
    // Mode tablette : interface agrandie pour le doigt (ts = facteur d'échelle tactile)
    readonly property bool touch: Tablet.active && s.tabletUi
    readonly property real ts: touch ? 1.3 : 1

    readonly property int fontSize: Math.round(13 * s.textScale * (touch ? 1.12 : 1))

    readonly property int radius: Math.round(s.radius * 0.64)
    readonly property int radiusLg: s.radius
    readonly property int barHeight: Math.round(38 * Math.max(1, s.textScale) * ts)
    // The new attached/compact styles are a little slimmer; spacing to the windows stays the same
    readonly property int barVisual: (barEdge || barConvex || barGrouped || barIslandAttached) ? Math.max(30, barHeight - 6) : barHeight
    readonly property int barEdgeFoot: Math.max(5, Math.min(9, Math.round(barVisual * 0.22)))
    readonly property int barExtent: barEdge ? barVisual - barEdgeFoot : barFlush ? barVisual : gap + barVisual
    // One gap everywhere: screen edge, bar, menus and tiles follow the windows' spacing setting.
    readonly property int gap: Math.max(4, s.gaps)

    // Animations : multiplicateurs appliqués à toutes les durées (tk) et à tous les ressorts (sk, dk)
    readonly property string animMode: s.animations
    readonly property bool animOn: animMode !== "aucune"      // no motion at all: behaviors are disabled
    readonly property real tk: animMode === "aucune" ? 0 : animMode === "rapide" ? 0.6 : 1
    readonly property real sk: animMode === "rapide" ? 2 : 1
    readonly property real dk: animMode === "rapide" ? 2 : 1

    readonly property int fast: Math.round(140 * tk)
    readonly property int med: Math.round(260 * tk)
    readonly property int slow: Math.round(420 * tk)
    readonly property real spring: 3.6 * sk
    readonly property real damping: Math.min(1, 0.26 * dk)
    readonly property real mass: 1.0
}
