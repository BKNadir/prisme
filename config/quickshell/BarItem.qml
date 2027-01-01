import QtQuick
import Quickshell

// Élément cliquable de la barre : icône (Nerd Font) + libellé optionnel.
// Au survol : pastille qui apparaît en fondu et icône qui grossit avec un ressort.
MouseArea {
    id: root

    property string icon: ""
    property string label: ""
    property string badge: ""
    property string band: ""
    property color iconColor: Theme.fg
    property bool active: false

    implicitWidth: row.implicitWidth + 16 + (root.band !== "" ? bandText.implicitWidth + 3 : 0)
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

    // High-band mark (5G / 6G) on the left of the Wi-Fi icon.
    Text {
        id: bandText
        visible: root.band !== ""
        text: root.band
        anchors.right: row.left
        anchors.rightMargin: 2
        anchors.verticalCenter: row.verticalCenter
        anchors.verticalCenterOffset: 4
        color: root.active ? Theme.accentOn(QsWindow.window?.screen?.name ?? "") : Theme.accentOn(QsWindow.window?.screen?.name ?? "")
        font.family: Theme.font
        font.pixelSize: Math.max(7, Math.round(Theme.fontSize * 0.58))
        font.weight: Font.Bold
        Behavior on color { ColorAnimation { duration: Animations.med } }
    }

    // Small Wi-Fi generation number at the lower right of the icon, like a smartphone badge.
    Rectangle {
        id: badgeBg
        visible: root.badge !== ""
        readonly property real badgeFont: Math.max(8, Math.round(Theme.fontSize * 0.62))
        width: Math.max(9, badgeText.implicitWidth + 4)
        height: badgeText.implicitHeight + 1
        radius: height / 2
        z: 3
        color: Theme.oled ? "#000000" : Theme.surface
        border.width: 1
        border.color: root.active ? Theme.accentLineOn(QsWindow.window?.screen?.name ?? "") : Theme.border
        x: row.x + glyph.x + glyph.width / 2 + ink.tightBoundingRect.width / 2 - width * 0.45 + 1
        y: row.y + glyph.y + glyph.height / 2 + ink.tightBoundingRect.height / 2 - height * 0.45
        Text {
            id: badgeText
            anchors.centerIn: parent
            text: root.badge
            color: root.active ? Theme.accentOn(QsWindow.window?.screen?.name ?? "") : root.iconColor
            font.family: Theme.font
            font.pixelSize: badgeBg.badgeFont
            font.weight: Font.Bold
        }
    }
}
