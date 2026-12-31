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
    height: 84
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
        anchors.topMargin: 10
        anchors.horizontalCenter: parent.horizontalCenter
        width: 78
        height: 30
        radius: 7
        color: Theme.surfaceHi
        clip: true

        // Islands: separate pills at the left, center and right
        Rectangle { visible: card.styleId === "islands"; x: 2; y: 8; width: 20; height: 14; radius: 7; color: card.ink }
        Rectangle { visible: card.styleId === "islands"; x: 29; y: 8; width: 20; height: 14; radius: 7; color: card.ink }
        Rectangle { visible: card.styleId === "islands"; x: 56; y: 8; width: 20; height: 14; radius: 7; color: card.ink }
        // One long floating bar
        Rectangle { visible: card.styleId === "unified"; x: 3; y: 8; width: 72; height: 14; radius: 7; color: card.ink }
        // One single centered island
        Rectangle { visible: card.styleId === "island"; x: 14; y: 8; width: 50; height: 14; radius: 7; color: card.ink }
        Rectangle { visible: card.styleId === "island"; x: 22; y: 12; width: 10; height: 6; radius: 3; color: preview.color }
        Rectangle { visible: card.styleId === "island"; x: 34; y: 12; width: 10; height: 6; radius: 3; color: preview.color }
        Rectangle { visible: card.styleId === "island"; x: 46; y: 12; width: 10; height: 6; radius: 3; color: preview.color }
        // Single centered island attached to the screen edge
        Rectangle { visible: card.styleId === "island_attached"; x: 14; y: 0; width: 50; height: 15; radius: 7; color: card.ink; topLeftRadius: 0; topRightRadius: 0; bottomLeftRadius: 7; bottomRightRadius: 7 }
        Rectangle { visible: card.styleId === "island_attached"; x: 22; y: 5; width: 10; height: 6; radius: 3; color: preview.color }
        Rectangle { visible: card.styleId === "island_attached"; x: 34; y: 5; width: 10; height: 6; radius: 3; color: preview.color }
        Rectangle { visible: card.styleId === "island_attached"; x: 46; y: 5; width: 10; height: 6; radius: 3; color: preview.color }
        // Edge bar attached to the screen edge
        Rectangle { visible: card.styleId === "edge"; x: 0; y: 0; width: 78; height: 15; radius: 6; color: card.ink; topLeftRadius: 0; topRightRadius: 0; bottomLeftRadius: 6; bottomRightRadius: 6 }
        // Convex: one thin bridge with three rounded lobes attached to the screen edge
        Rectangle { visible: card.styleId === "convex"; x: 0; y: 0; width: 78; height: 4; radius: 0; color: card.ink }
        Rectangle { visible: card.styleId === "convex"; x: 0; y: 0; width: 25; height: 15; radius: 6; color: card.ink; topLeftRadius: 0; topRightRadius: 0; bottomLeftRadius: 0; bottomRightRadius: 6 }
        Rectangle { visible: card.styleId === "convex"; x: 28; y: 0; width: 22; height: 22; radius: 6; color: card.ink; topLeftRadius: 0; topRightRadius: 0; bottomLeftRadius: 6; bottomRightRadius: 6 }
        Rectangle { visible: card.styleId === "convex"; x: 53; y: 0; width: 25; height: 15; radius: 6; color: card.ink; topLeftRadius: 0; topRightRadius: 0; bottomLeftRadius: 6; bottomRightRadius: 0 }
    }
    Text {
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 8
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
