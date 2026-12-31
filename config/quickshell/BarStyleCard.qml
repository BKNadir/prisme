import QtQuick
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
        clip: true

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
        Rectangle { visible: card.styleId === "island_attached"; x: 26; y: 0; width: 68; height: 16; radius: 8; color: card.ink; topLeftRadius: 0; topRightRadius: 0; bottomLeftRadius: 8; bottomRightRadius: 8 }
        Rectangle { visible: card.styleId === "island_attached"; x: 34; y: 5; width: 14; height: 6; radius: 3; color: preview.color }
        Rectangle { visible: card.styleId === "island_attached"; x: 52; y: 5; width: 14; height: 6; radius: 3; color: preview.color }
        Rectangle { visible: card.styleId === "island_attached"; x: 70; y: 5; width: 14; height: 6; radius: 3; color: preview.color }
        // Full-width attached bar: one plain rectangle on the screen edge
        Rectangle { visible: card.styleId === "full"; x: 0; y: 0; width: preview.width; height: 16; radius: 0; color: card.ink }
        // Side islands: separate islands attached to the top edge, with outward rounded top corners
        Rectangle { visible: card.styleId === "side_islands"; x: 0; y: 0; width: 28; height: 16; radius: 8; color: card.ink; topLeftRadius: 0; topRightRadius: 0; bottomLeftRadius: 0 }
        Rectangle { visible: card.styleId === "side_islands"; x: 46; y: 0; width: 28; height: 16; radius: 8; color: card.ink; topLeftRadius: 0; topRightRadius: 0 }
        Rectangle { visible: card.styleId === "side_islands"; x: 92; y: 0; width: 28; height: 16; radius: 8; color: card.ink; topLeftRadius: 0; topRightRadius: 0; bottomRightRadius: 0 }
        BarFlare { visible: card.styleId === "side_islands"; corner: "top-right"; x: 28; y: 0; size: 8; color: card.ink }
        BarFlare { visible: card.styleId === "side_islands"; corner: "top-left"; x: 38; y: 0; size: 8; color: card.ink }
        BarFlare { visible: card.styleId === "side_islands"; corner: "top-right"; x: 74; y: 0; size: 8; color: card.ink }
        BarFlare { visible: card.styleId === "side_islands"; corner: "top-left"; x: 84; y: 0; size: 8; color: card.ink }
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
