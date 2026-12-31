import QtQuick
import QtQuick.Shapes
import Quickshell

// A card choosing one of the bar styles in Réglages → Barre.
Item {
    id: card
    property string styleId: ""
    property string label: ""
    property bool selected: false
    signal picked()
    width: 180
    height: 96
    readonly property string screen: (QsWindow.window && QsWindow.window.screen && QsWindow.window.screen.name) ? QsWindow.window.screen.name : ""
    readonly property color ink: card.selected ? Theme.accentOn(card.screen) : Theme.fgDim

    Rectangle {
        anchors.fill: parent
        radius: Theme.radius
        color: card.selected ? Theme.accentSoft : Theme.surface
        border.width: card.selected ? 2 : 1
        border.color: card.selected ? Theme.accentOn(card.screen) : Theme.border
    }
    Rectangle {
        id: preview
        anchors.top: parent.top
        anchors.topMargin: 12
        anchors.horizontalCenter: parent.horizontalCenter
        width: 120
        height: 40
        radius: 10
        color: Theme.surfaceHi

        // Islands: separate pills at the left, center and right
        Rectangle { visible: card.styleId === "islands"; x: 3; y: 12; width: 28; height: 16; radius: 8; color: card.ink }
        Rectangle { visible: card.styleId === "islands"; x: 46; y: 12; width: 28; height: 16; radius: 8; color: card.ink }
        Rectangle { visible: card.styleId === "islands"; x: 89; y: 12; width: 28; height: 16; radius: 8; color: card.ink }
        // One long floating bar
        Rectangle { visible: card.styleId === "unified"; x: 4; y: 12; width: 112; height: 16; radius: 8; color: card.ink }
        // One single centered island
        Rectangle { visible: card.styleId === "island"; x: 26; y: 12; width: 68; height: 16; radius: 8; color: card.ink }
        Rectangle { visible: card.styleId === "island"; x: 34; y: 17; width: 14; height: 6; radius: 3; color: preview.color }
        Rectangle { visible: card.styleId === "island"; x: 52; y: 17; width: 14; height: 6; radius: 3; color: preview.color }
        Rectangle { visible: card.styleId === "island"; x: 70; y: 17; width: 14; height: 6; radius: 3; color: preview.color }
        // Single centered island attached to the screen edge
        Rectangle { visible: card.styleId === "island_attached"; x: 26; y: 0; width: 68; height: 18; radius: 9; color: card.ink; topLeftRadius: 0; topRightRadius: 0; bottomLeftRadius: 9; bottomRightRadius: 9 }
        Rectangle { visible: card.styleId === "island_attached"; x: 34; y: 6; width: 14; height: 6; radius: 3; color: preview.color }
        Rectangle { visible: card.styleId === "island_attached"; x: 52; y: 6; width: 14; height: 6; radius: 3; color: preview.color }
        Rectangle { visible: card.styleId === "island_attached"; x: 70; y: 6; width: 14; height: 6; radius: 3; color: preview.color }
        // Edge: full-width bar attached to the screen edge, straight sides, curved feet below
        Shape {
            visible: card.styleId === "edge"
            width: preview.width
            height: preview.height
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                fillColor: card.ink
                strokeColor: "transparent"
                strokeWidth: 0
                PathSvg { path: "M 0 0 L 120 0 L 120 20 C 120 17.2, 115.5 15, 111 15 L 9 15 C 4.5 15, 0 17.2, 0 20 Z" }
            }
        }
        // Convex: thin bridge with three rounded lobes attached to the screen edge
        Rectangle { visible: card.styleId === "convex"; x: 0; y: 0; width: 120; height: 4; radius: 0; color: card.ink }
        Rectangle { visible: card.styleId === "convex"; x: 0; y: 0; width: 38; height: 20; radius: 8; color: card.ink; topLeftRadius: 0; topRightRadius: 0; bottomLeftRadius: 8; bottomRightRadius: 8 }
        Rectangle { visible: card.styleId === "convex"; x: 43; y: 0; width: 34; height: 20; radius: 8; color: card.ink; topLeftRadius: 0; topRightRadius: 0; bottomLeftRadius: 8; bottomRightRadius: 8 }
        Rectangle { visible: card.styleId === "convex"; x: 82; y: 0; width: 38; height: 20; radius: 8; color: card.ink; topLeftRadius: 0; topRightRadius: 0; bottomLeftRadius: 8; bottomRightRadius: 8 }
    }
    Text {
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 9
        anchors.horizontalCenter: parent.horizontalCenter
        text: card.label
        color: card.selected ? Theme.fg : Theme.fgDim
        font.family: Theme.font
        font.pixelSize: Theme.fontSize - 2
        font.weight: card.selected ? Font.DemiBold : Font.Normal
    }
    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: card.picked()
    }
}
