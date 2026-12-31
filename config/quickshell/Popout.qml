import QtQuick

// Carte en verre qui s'ouvre avec un effet « goutte » : étirement élastique (ressort) + fondu.
// `shown` reste vrai pendant l'animation de fermeture, pour garder la fenêtre affichée.
Item {
    id: root

    property bool open: false
    property bool strong: true
    property real originX: width / 2
    property real originY: 0
    default property alias content: inner.data

    readonly property bool shown: open || opacity > 0.01

    opacity: open ? 1 : 0
    Behavior on opacity {
        NumberAnimation { duration: root.open ? Animations.med : Animations.fast; easing.type: Easing.OutCubic }
    }

    transform: [
        Scale {
            id: sc
            origin.x: root.originX
            origin.y: root.originY
            xScale: root.open ? 1 : 0.86
            yScale: root.open ? 1 : 0.55
            Behavior on xScale {
                enabled: Animations.animOn
                SpringAnimation { spring: Animations.spring; damping: Animations.damping; mass: Animations.mass; epsilon: 0.002 }
            }
            Behavior on yScale {
                enabled: Animations.animOn
                SpringAnimation { spring: Animations.spring * 0.85; damping: Animations.damping; mass: Animations.mass; epsilon: 0.002 }
            }
        },
        Translate {
            y: root.open ? 0 : -10
            Behavior on y {
                enabled: Animations.animOn
                SpringAnimation { spring: Animations.spring; damping: Math.min(1, 0.35 * Animations.dk) }
            }
        }
    ]

    Glass {
        anchors.fill: parent
        strong: root.strong
    }

    Item {
        id: inner
        anchors.fill: parent
    }
}
