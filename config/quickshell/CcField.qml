import QtQuick
import Quickshell

// Champ texte en verre. `accepted(text)` sur Entrée. Ouvre le clavier tactile en mode tablette.
// `password`: texte masqué par des formes colorées et petit œil pour l'afficher (survol ou clic).
Rectangle {
    id: root
    property alias text: input.text
    property string placeholder: ""
    property bool password: false
    property bool revealable: true
    property bool pinnedReveal: false   // clicked eye: keep the password visible
    property bool invalid: false
    property alias input: input
    readonly property bool revealed: root.password && root.revealable
        && (root.pinnedReveal || eyeArea.containsMouse)
    readonly property bool masked: root.password && !root.revealed
    signal accepted(string text)

    implicitWidth: 260
    implicitHeight: Theme.touch ? 44 : 36
    radius: height / 2
    color: Theme.surface
    border.width: 1
    border.color: root.invalid ? Theme.bad
        : input.activeFocus ? Theme.accentOn(QsWindow.window?.screen?.name ?? "") : Theme.border
    Behavior on border.color { ColorAnimation { duration: Animations.fast } }

    // Masked shapes sit behind a transparent TextInput so the real text, caret and
    // selection still work; monospace keeps one shape per character aligned with the caret.
    Text {
        x: input.x
        y: input.y
        width: input.width
        height: input.height
        visible: root.masked && input.text !== ""
        text: root.masked ? PasswordMask.mask(input.text) : ""
        verticalAlignment: Text.AlignVCenter
        color: Theme.fg
        font.family: root.masked ? Theme.iconFont : Theme.font
        font.pixelSize: root.masked ? Theme.fontSize + 2 : Theme.fontSize
        font.letterSpacing: root.masked ? Math.round(Theme.fontSize * 0.32) : 0
        clip: true
    }
    TextInput {
        id: input
        anchors.fill: parent
        anchors.leftMargin: 16
        anchors.rightMargin: root.password && root.revealable ? 40 : 16
        verticalAlignment: TextInput.AlignVCenter
        color: root.masked ? "transparent" : Theme.fg
        selectionColor: Theme.accentSoftOn(QsWindow.window?.screen?.name ?? "")
        selectedTextColor: root.masked ? "transparent" : Theme.fg
        echoMode: TextInput.Normal
        inputMethodHints: root.masked
            ? (Qt.ImhHiddenText | Qt.ImhNoPredictiveText | Qt.ImhSensitiveData) : Qt.ImhNone
        font.family: root.masked ? Theme.iconFont : Theme.font
        font.pixelSize: root.masked ? Theme.fontSize + 2 : Theme.fontSize
        font.letterSpacing: root.masked ? Math.round(Theme.fontSize * 0.32) : 0
        clip: true
        cursorDelegate: Rectangle {
            width: 2
            height: Math.max(12, Math.round(input.font.pixelSize * 1.25))
            color: Theme.accentOn(QsWindow.window?.screen?.name ?? "")
            visible: input.activeFocus
        }
        onAccepted: root.accepted(text)
        onActiveFocusChanged: if (activeFocus && Tablet.active && Settings.data.oskAuto) ShellState.oskOpen = true
    }
    Text {
        anchors.fill: input
        verticalAlignment: Text.AlignVCenter
        visible: input.text === "" && input.preeditText === ""
        text: root.placeholder
        color: Theme.fgDim
        font.family: Theme.font
        font.pixelSize: Theme.fontSize
        elide: Text.ElideRight
    }
    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.NoButton
        cursorShape: Qt.IBeamCursor
    }
    MouseArea {
        id: eyeArea
        visible: root.password && root.revealable
        anchors.right: parent.right
        anchors.rightMargin: 4
        anchors.verticalCenter: parent.verticalCenter
        width: 32
        height: parent.height
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: {
            root.pinnedReveal = !root.pinnedReveal;
            input.forceActiveFocus();
        }

        Rectangle {
            anchors.centerIn: parent
            width: 26
            height: 26
            radius: 13
            color: eyeArea.containsMouse ? Theme.surfaceHi : "transparent"
            Behavior on color { ColorAnimation { duration: Animations.fast } }
        }
        Text {
            anchors.centerIn: parent
            text: (root.pinnedReveal || eyeArea.containsMouse) ? "󰈉" : "󰈈"
            color: (root.pinnedReveal || eyeArea.containsMouse) ? Theme.fg : Theme.fgDim
            font.family: Theme.iconFont
            font.pixelSize: 16
        }
    }
}
