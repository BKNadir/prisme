import QtQuick
import Quickshell

// The layer of a card while it comes apart or together (shaders/note.frag). It goes over the edges, for what sticks out.
Item {
    id: root
    property var source: null          // given by the layer
    property NoteMotion by: null
    ShaderEffect {
        anchors.fill: parent
        anchors.margins: -margin
        property real margin: root.by?.margin ?? 0
        property var source: root.source
        property real a: root.by?.a ?? 0
        property real mode: root.by ? root.by.drawn.indexOf(root.by.how) : 0
        property real side: root.by?.side ?? 1
        property color hue: Theme.accentOn(QsWindow.window?.screen?.name ?? "")
        property size size: Qt.size(width, height)
        property real grain: root.width > 200 ? 1 : 0.5
        fragmentShader: Qt.resolvedUrl("shaders/note.frag.qsb")
    }
}
