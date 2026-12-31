import QtQuick
import Quickshell

// Élément cliquable de la barre : icône (Nerd Font) + libellé optionnel.
// Au survol : pastille qui apparaît en fondu et icône qui grossit avec un ressort.
MouseArea {
    id: root

    property string icon: ""
    property string label: ""
    property color iconColor: Theme.fg
    property bool active: false

    implicitWidth: row.implicitWidth + 16
    implicitHeight: Theme.barHeight - 10
    hoverEnabled: true
    acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
    cursorShape: Qt.PointingHandCursor

    Rectangle {
        anchors.fill: parent
        radius: height / 2
        color: root.active ? Theme.accentSoftOn(QsWindow.window?.screen?.name ?? "") : Theme.surfaceHi
        opacity: root.containsMouse || root.active ? 1 : 0
        scale: root.containsMouse || root.active ? 1 : 0.7
        Behavior on opacity { NumberAnimation { duration: Animations.med; easing.type: Easing.OutCubic } }
        Behavior on scale {
            enabled: Animations.animOn
            SpringAnimation { spring: 4 * Animations.sk; damping: Math.min(1, 0.3 * Animations.dk) }
        }
        Behavior on color { ColorAnimation { duration: Animations.med } }
    }

    Row {
        id: row
        anchors.centerIn: parent
        spacing: 6

        // Centred on what is drawn: the font leaves uneven room around its icons.
        TextMetrics {
            id: ink
            font: glyph.font
            text: root.icon
        }
        Text {
            id: glyph
            anchors.verticalCenter: parent.verticalCenter
            transform: Translate {
                x: glyph.width / 2 - ink.tightBoundingRect.x - ink.tightBoundingRect.width / 2
                y: glyph.height / 2 - glyph.baselineOffset - ink.tightBoundingRect.y - ink.tightBoundingRect.height / 2
            }
            text: root.icon
            color: root.active ? Theme.accentOn(QsWindow.window?.screen?.name ?? "") : root.iconColor
            font.family: Theme.iconFont
            font.pixelSize: Theme.fontSize + 3
            scale: root.pressed ? 0.85 : root.containsMouse ? 1.12 : 1
            Behavior on scale {
                enabled: Animations.animOn
                SpringAnimation { spring: 5 * Animations.sk; damping: Math.min(1, 0.25 * Animations.dk) }
            }
            Behavior on color { ColorAnimation { duration: Animations.med } }
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            visible: root.label !== ""
            text: root.label
            color: Theme.fg
            font.family: Theme.font
            font.pixelSize: Theme.fontSize
            font.weight: Font.Medium
        }
    }
}
