import QtQuick
import Quickshell

// Where the phone's sound is heard: on the phone (or its headset), or on this computer.
// Two speaker pills: speaker + phone, speaker + computer.
Row {
    id: root
    spacing: 8
    visible: Phone.phone !== null

    Repeater {
        model: [
            { here: false, icon: "󰄜", name: I18n.t("AUDIO_ON_PHONE") },
            { here: true, icon: "󰌢", name: I18n.t("AUDIO_ON_PC") }
        ]
        delegate: MouseArea {
            id: chip
            required property var modelData
            readonly property bool current: Phone.soundHere === modelData.here
            width: Math.round(66 * Theme.ts)
            height: Math.round(34 * Theme.ts)
            hoverEnabled: true
            enabled: !Phone.soundMoving
            opacity: Phone.soundMoving ? 0.5 : 1
            cursorShape: Qt.PointingHandCursor
            onClicked: if (!current) Phone.moveSound(modelData.here)

            Rectangle {
                anchors.fill: parent
                radius: height / 2
                color: chip.current ? Theme.accentSoftOn(QsWindow.window?.screen?.name ?? "")
                                    : (chip.containsMouse ? Theme.surfaceHi : Theme.surface)
                border.width: 1
                border.color: chip.current ? Theme.accentLineOn(QsWindow.window?.screen?.name ?? "") : Theme.border
                Behavior on color { ColorAnimation { duration: Animations.med } }
            }
            Row {
                anchors.centerIn: parent
                spacing: 6
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    // Active route: full speaker; inactive route: muted speaker, greyed
                    text: chip.current ? "󰕾" : "󰖁"
                    color: chip.current ? Theme.accentOn(QsWindow.window?.screen?.name ?? "") : Theme.fgDim
                    font.family: Theme.iconFont
                    font.pixelSize: Math.round(14 * Theme.ts)
                }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: chip.modelData.icon
                    color: chip.current ? Theme.accentOn(QsWindow.window?.screen?.name ?? "") : Theme.fgDim
                    font.family: Theme.iconFont
                    font.pixelSize: Math.round(17 * Theme.ts)
                }
            }
        }
    }
}
