import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Services.Polkit

// Agent d'authentification polkit (remplace polkit-gnome / hyprpolkitagent).
Scope {
    id: root

    PolkitAgent { id: agent }

    readonly property var flow: agent.flow

    Connections {
        target: root.flow
        ignoreUnknownSignals: true
        function onAuthenticationFailed() { polkitField.text = ""; }
    }

    PanelWindow {
        visible: agent.isActive
        screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]
        anchors { top: true; bottom: true; left: true; right: true }
        color: Qt.rgba(0, 0, 0, 0.5)
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
        WlrLayershell.namespace: "qs-polkit"

        onVisibleChanged: if (visible) { polkitField.text = ""; polkitField.input.forceActiveFocus(); }

        Popout {
            open: agent.isActive
            anchors.centerIn: parent
            width: 440
            height: box.implicitHeight + 40
            originY: height / 2

            Column {
                id: box
                anchors.centerIn: parent
                width: parent.width - 40
                spacing: 12

                Row {
                    spacing: 10
                    Text { text: "󰒃"; color: Theme.accentOn(QsWindow.window?.screen?.name ?? ""); font.family: Theme.iconFont; font.pixelSize: Theme.fontSize + 4; font.bold: true }
                    Text { text: I18n.t("AUTH_REQUIRED"); color: Theme.accentOn(QsWindow.window?.screen?.name ?? ""); font.family: Theme.font; font.pixelSize: Theme.fontSize + 4; font.bold: true }
                }

                Text {
                    width: parent.width
                    text: root.flow?.message ?? ""
                    wrapMode: Text.Wrap
                    color: Theme.fg
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSize
                }

                Text {
                    width: parent.width
                    visible: text !== ""
                    text: root.flow?.supplementaryMessage ?? ""
                    wrapMode: Text.Wrap
                    color: root.flow?.supplementaryIsError ? Theme.bad : Theme.fgDim
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSize - 1
                }

                CcField {
                    id: polkitField
                    width: parent.width
                    height: 40
                    password: !(root.flow?.responseVisible ?? false)
                    revealable: true
                    enabled: root.flow?.isResponseRequired ?? false
                    placeholder: root.flow?.inputPrompt || I18n.t("PWD")
                    onAccepted: (text) => { if (root.flow && text !== "") root.flow.submit(text); }
                    Keys.onEscapePressed: root.flow?.cancelAuthenticationRequest()
                }

                Row {
                    anchors.right: parent.right
                    spacing: 8

                    Repeater {
                        model: [
                            { label: I18n.t("CANCEL"), primary: false },
                            { label: I18n.t("CONFIRM"), primary: true }
                        ]

                        delegate: MouseArea {
                            id: b
                            required property var modelData
                            width: 100
                            height: 34
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (!root.flow) return;
                                if (modelData.primary) {
                                    if (polkitField.text !== "") root.flow.submit(polkitField.text);
                                } else {
                                    root.flow.cancelAuthenticationRequest();
                                }
                            }

                            Rectangle {
                                anchors.fill: parent
                                radius: Theme.radius
                                color: b.modelData.primary ? Theme.accentOn(QsWindow.window?.screen?.name ?? "") : (b.containsMouse ? Theme.surfaceHi : Theme.surface)
                                opacity: b.containsMouse ? 0.9 : 1
                            }
                            Text {
                                anchors.centerIn: parent
                                text: b.modelData.label
                                color: b.modelData.primary ? Theme.bg : Theme.fg
                                font.family: Theme.font
                                font.pixelSize: Theme.fontSize
                            }
                        }
                    }
                }
            }
        }
    }
}
