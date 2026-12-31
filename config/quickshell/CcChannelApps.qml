import QtQuick
import Quickshell
import Quickshell.Widgets

// Applications window of a playback channel (ShellState.channelApps): the apps using it,
// and the choice to add others.
Item {
    id: root

    readonly property string req: ShellState.channelApps
    property string shownId: ""
    onReqChanged: if (req !== "") {
        shownId = req;
        search.text = "";
        box.forceActiveFocus();
    }

    readonly property var channel: Channels.list.find(c => c.id === root.shownId) ?? null
    readonly property var currentApps: root.shownId !== "" ? Channels.appsOf(root.shownId) : []
    readonly property var availableApps: root.shownId !== "" ? Channels.choices(root.shownId) : []
    readonly property var filtered: {
        const q = search.text.trim().toLowerCase();
        if (q === "") return availableApps;
        return availableApps.filter(a => (a.name + " " + (a.kind ?? "")).toLowerCase().includes(q));
    }

    visible: scrim.opacity > 0.01
    enabled: req !== ""

    function close(): void { ShellState.channelApps = ""; }
    function matchOf(a: var): var { return a?.match ?? []; }
    function isPlaying(a: var): bool { return Channels.plays(root.matchOf(a)); }
    function iconOf(a: var): string {
        const id = a?.key ?? a?.id ?? "";
        return a?.icon || a?.auto?.icon || Channels.installed.find(x => x.id === id)?.icon || "";
    }
    function metaOf(a: var): string {
        if (root.isPlaying(a)) return I18n.t("PLAYING_NOW");
        const kind = a?.auto?.kind ?? a?.kind ?? Channels.installed.find(x => x.id === (a?.key ?? a?.id))?.kind ?? "";
        return kind !== "" && Channels.kinds[kind] ? I18n.t(Channels.kinds[kind].name) : "";
    }

    component AppIcon: Rectangle {
        id: icon
        property string name: ""
        width: 34
        height: 34
        radius: 10
        color: Theme.surface
        border.width: 1
        border.color: Theme.border
        IconImage {
            anchors.centerIn: parent
            implicitSize: 22
            source: Quickshell.iconPath(icon.name, "application-x-executable")
        }
    }

    component RowButton: MouseArea {
        id: btn
        property string icon: ""
        property bool danger: false
        property bool add: false
        width: 30
        height: 30
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        Rectangle {
            anchors.fill: parent
            radius: height / 2
            color: btn.add ? Theme.accentSoftOn(QsWindow.window?.screen?.name ?? "")
                : btn.containsMouse && btn.danger ? Qt.rgba(Theme.bad.r, Theme.bad.g, Theme.bad.b, 0.16)
                : btn.containsMouse ? Theme.surfaceHi : Theme.surface
            border.width: 1
            border.color: btn.add ? (btn.containsMouse ? Theme.accentOn(QsWindow.window?.screen?.name ?? "") : Theme.accentLineOn(QsWindow.window?.screen?.name ?? ""))
                : btn.containsMouse && btn.danger ? Theme.bad : Theme.border
            Behavior on color { ColorAnimation { duration: Animations.fast } }
            Behavior on border.color { ColorAnimation { duration: Animations.fast } }
        }
        Text {
            anchors.centerIn: parent
            text: btn.icon
            color: btn.add ? Theme.accentOn(QsWindow.window?.screen?.name ?? "")
                : btn.containsMouse && btn.danger ? Theme.bad : Theme.fgDim
            font.family: Theme.iconFont
            font.pixelSize: 15
        }
    }

    component CurrentRow: Rectangle {
        id: row
        required property var app
        width: parent.width
        height: 50
        radius: Theme.radius - 2
        color: Theme.surface
        border.width: 1
        border.color: Theme.border

        AppIcon { anchors.left: parent.left; anchors.leftMargin: 9; anchors.verticalCenter: parent.verticalCenter; name: root.iconOf(row.app) }
        Column {
            anchors.left: parent.left
            anchors.leftMargin: 53
            anchors.right: removeBtn.left
            anchors.rightMargin: 10
            anchors.verticalCenter: parent.verticalCenter
            spacing: 1
            Text {
                width: parent.width
                text: row.app.name
                elide: Text.ElideRight
                color: Theme.fg
                font.family: Theme.font
                font.pixelSize: Theme.fontSize
            }
            Row {
                spacing: 5
                visible: root.isPlaying(row.app) || root.metaOf(row.app) !== ""
                Rectangle {
                    visible: root.isPlaying(row.app)
                    anchors.verticalCenter: parent.verticalCenter
                    width: 6
                    height: 6
                    radius: 3
                    color: Theme.good
                }
                Text {
                    text: root.metaOf(row.app)
                    color: root.isPlaying(row.app) ? Theme.good : Theme.fgDim
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSize - 3
                }
            }
        }
        RowButton {
            id: removeBtn
            anchors.right: parent.right
            anchors.rightMargin: 7
            anchors.verticalCenter: parent.verticalCenter
            icon: "󰍴"
            danger: true
            onClicked: Channels.take(row.app.key, root.shownId)
        }
    }

    component ChoiceRow: Rectangle {
        id: row
        required property var app
        width: parent.width
        height: 50
        radius: Theme.radius - 2
        color: Theme.surface
        border.width: 1
        border.color: Theme.border

        AppIcon { anchors.left: parent.left; anchors.leftMargin: 9; anchors.verticalCenter: parent.verticalCenter; name: root.iconOf(row.app) }
        Column {
            anchors.left: parent.left
            anchors.leftMargin: 53
            anchors.right: addBtn.left
            anchors.rightMargin: 10
            anchors.verticalCenter: parent.verticalCenter
            spacing: 1
            Text {
                width: parent.width
                text: row.app.name
                elide: Text.ElideRight
                color: Theme.fg
                font.family: Theme.font
                font.pixelSize: Theme.fontSize
            }
            Row {
                spacing: 5
                visible: root.isPlaying(row.app) || root.metaOf(row.app) !== ""
                Rectangle {
                    visible: root.isPlaying(row.app)
                    anchors.verticalCenter: parent.verticalCenter
                    width: 6
                    height: 6
                    radius: 3
                    color: Theme.good
                }
                Text {
                    text: root.metaOf(row.app)
                    color: root.isPlaying(row.app) ? Theme.good : Theme.fgDim
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSize - 3
                }
            }
        }
        RowButton {
            id: addBtn
            anchors.right: parent.right
            anchors.rightMargin: 7
            anchors.verticalCenter: parent.verticalCenter
            icon: "󰐕"
            add: true
            onClicked: Channels.put(row.app, root.shownId)
        }
    }

    Rectangle {
        id: scrim
        anchors.fill: parent
        radius: Theme.radiusLg
        color: Qt.rgba(0, 0, 0, 0.6)
        opacity: root.req !== "" ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Animations.med; easing.type: Easing.OutCubic } }
        MouseArea { anchors.fill: parent; onClicked: root.close() }
    }

    Glass {
        id: box
        strong: true
        anchors.centerIn: parent
        width: Math.min(parent.width - 80, 560)
        height: Math.min(parent.height - 80, 620)
        radius: Theme.radiusLg
        focus: true
        opacity: root.req !== "" ? 1 : 0
        scale: root.req !== "" ? 1 : 0.92
        Behavior on opacity { NumberAnimation { duration: Animations.med; easing.type: Easing.OutCubic } }
        Behavior on scale {
            enabled: Animations.animOn
            SpringAnimation { spring: 4.5 * Animations.sk; damping: Math.min(1, 0.3 * Animations.dk); epsilon: 0.005 }
        }
        Keys.onEscapePressed: root.close()
        MouseArea { anchors.fill: parent }

        Item {
            id: head
            x: 18
            y: 16
            width: parent.width - 36
            height: 52

            Rectangle {
                id: mark
                width: 38
                height: 38
                radius: 12
                color: Theme.accentSoftOn(QsWindow.window?.screen?.name ?? "")
                border.width: 1
                border.color: Theme.border
                Text {
                    anchors.centerIn: parent
                    text: "󰀻"
                    color: Theme.accentOn(QsWindow.window?.screen?.name ?? "")
                    font.family: Theme.iconFont
                    font.pixelSize: 18
                }
            }
            Column {
                anchors.left: mark.right
                anchors.leftMargin: 12
                anchors.right: closeBtn.left
                anchors.rightMargin: 10
                anchors.verticalCenter: mark.verticalCenter
                spacing: 1
                Text {
                    width: parent.width
                    text: root.channel?.name ?? ""
                    elide: Text.ElideRight
                    color: Theme.accentOn(QsWindow.window?.screen?.name ?? "")
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSize - 3
                    font.weight: Font.DemiBold
                    font.letterSpacing: 0.7
                    font.capitalization: Font.AllUppercase
                }
                Text {
                    width: parent.width
                    text: I18n.t("APPS")
                    elide: Text.ElideRight
                    color: Theme.fg
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSize + 3
                    font.weight: Font.DemiBold
                }
                Text {
                    width: parent.width
                    text: root.currentApps.length === 1 ? I18n.t("CHANNEL_APPS_SUB_ONE") : I18n.t("CHANNEL_APPS_SUB_X", [root.currentApps.length])
                    elide: Text.ElideRight
                    color: Theme.fgDim
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSize - 2
                }
            }
            MouseArea {
                id: closeBtn
                anchors.right: parent.right
                anchors.top: parent.top
                width: 30
                height: 30
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.close()
                Rectangle {
                    anchors.fill: parent
                    radius: 15
                    color: closeBtn.containsMouse ? Theme.surfaceHi : Theme.surface
                }
                Text {
                    anchors.centerIn: parent
                    text: "󰅖"
                    color: closeBtn.containsMouse ? Theme.fg : Theme.fgDim
                    font.family: Theme.iconFont
                    font.pixelSize: 14
                }
            }
        }

        Rectangle {
            id: divider
            anchors.top: head.bottom
            anchors.topMargin: 10
            x: 18
            width: parent.width - 36
            height: 1
            color: Theme.border
        }

        Flickable {
            id: scroll
            anchors.top: divider.bottom
            anchors.topMargin: 10
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.leftMargin: 18
            anchors.rightMargin: 18
            anchors.bottomMargin: 14
            contentWidth: width
            contentHeight: col.implicitHeight
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            interactive: contentHeight > height

            Column {
                id: col
                width: scroll.width
                spacing: 14

                // In this channel
                Row {
                    width: parent.width
                    spacing: 8
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: I18n.t("CHANNEL_APPS_IN")
                        color: Theme.fgDim
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSize - 3
                        font.weight: Font.Bold
                        font.capitalization: Font.AllUppercase
                        font.letterSpacing: 0.6
                    }
                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        width: countText.implicitWidth + 12
                        height: 20
                        radius: 10
                        color: Theme.surfaceHi
                        Text {
                            id: countText
                            anchors.centerIn: parent
                            text: root.currentApps.length
                            color: Theme.fgDim
                            font.family: Theme.font
                            font.pixelSize: Theme.fontSize - 3
                            font.weight: Font.DemiBold
                        }
                    }
                }

                Column {
                    width: parent.width
                    spacing: 6
                    Repeater {
                        model: root.currentApps
                        delegate: CurrentRow { required property var modelData; app: modelData }
                    }
                }

                Text {
                    visible: root.currentApps.length === 0
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.WordWrap
                    topPadding: 6
                    bottomPadding: 6
                    text: I18n.t("CHANNEL_APPS_EMPTY_CURRENT")
                    color: Theme.fgDim
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSize - 2
                }

                // Add an application
                Text {
                    width: parent.width
                    topPadding: 2
                    text: I18n.t("CHANNEL_APPS_ADD")
                    color: Theme.fgDim
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSize - 3
                    font.weight: Font.Bold
                    font.capitalization: Font.AllUppercase
                    font.letterSpacing: 0.6
                }

                CcField {
                    id: search
                    width: parent.width
                    placeholder: I18n.t("CHANNEL_APPS_SEARCH")
                    input.Keys.onEscapePressed: root.close()
                }

                Column {
                    width: parent.width
                    spacing: 6
                    Repeater {
                        model: root.filtered
                        delegate: ChoiceRow { required property var modelData; app: modelData }
                    }
                }

                Text {
                    visible: root.filtered.length === 0
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.WordWrap
                    topPadding: 6
                    bottomPadding: 6
                    text: root.availableApps.length === 0 ? I18n.t("CHANNEL_APPS_ALL_ADDED") : I18n.t("CHANNEL_APPS_EMPTY_AVAILABLE")
                    color: Theme.fgDim
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSize - 2
                }

                Item { width: 1; height: 2 }
            }
        }
    }
}
