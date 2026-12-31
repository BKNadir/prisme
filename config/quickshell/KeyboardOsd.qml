import QtQuick
import Quickshell
import Quickshell.Wayland

// The layouts of the keyboard for a moment, the new one lit, when the shortcut goes to the next one.
Scope {
    id: root
    property bool shown: false
    Connections {
        target: Layouts
        function onSwitched(): void { root.shown = true; hide.restart(); }
    }
    Timer { id: hide; interval: 1500; onTriggered: root.shown = false }

    PanelWindow {
        visible: root.shown || pill.opacity > 0.01
        anchors.bottom: true
        exclusionMode: ExclusionMode.Ignore
        implicitWidth: pill.width + 40
        implicitHeight: 150
        color: "transparent"
        mask: Region {}
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "qs-osd"

        Glass {
            id: pill
            strong: true
            width: names.implicitWidth + 16
            height: 52
            radius: 26
            anchors.horizontalCenter: parent.horizontalCenter
            y: root.shown ? parent.height - height - 60 - (Theme.barBottom ? Theme.barExtent + Theme.gap : 0) : parent.height
            opacity: root.shown ? 1 : 0
            Behavior on y {
                enabled: Animations.animOn
                SpringAnimation { spring: 3.5 * Animations.sk; damping: Math.min(1, 0.28 * Animations.dk) }
            }
            Behavior on opacity { NumberAnimation { duration: Animations.med } }
            Row {
                id: names
                anchors.centerIn: parent
                spacing: 4
                Repeater {
                    model: Layouts.list
                    Rectangle {
                        required property var modelData
                        required property int index
                        readonly property bool on: index === Layouts.index
                        width: name.implicitWidth + 32
                        height: 36
                        radius: 18
                        color: on ? Theme.accentOn(QsWindow.window?.screen?.name ?? "") : "transparent"
                        Behavior on color { ColorAnimation { duration: Animations.med } }
                        Text {
                            id: name
                            anchors.centerIn: parent
                            text: Layouts.nameOf(parent.modelData)
                            color: parent.on ? Theme.accentInk : Theme.fg
                            font.family: Theme.font
                            font.pixelSize: Theme.fontSize
                            font.weight: Font.DemiBold
                        }
                    }
                }
            }
        }
    }
}
