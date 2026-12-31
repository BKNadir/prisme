import QtQuick
import Quickshell
import Quickshell.Services.Pipewire

// Sound channels: playback channels for the apps, recording channels (virtual microphones) and their
// volumes. Wave Link-like: one strip per channel, app chips, per-channel routing and levels.
Column {
    id: root
    property bool pageActive: true
    property var outputs: []            // the devices of the PC (nodes)
    property var inputs: []
    property var nameOf: n => n.description
    property string renaming: ""
    spacing: 16

    // The playback kinds that have no channel yet, or a custom playback channel
    function addChannel(): void {
        const left = Object.keys(Channels.kinds).filter(k => !Channels.playback.some(c => c.kind === k));
        const own = () => Channels.add([{ name: I18n.t("CHANNEL_X", [Channels.playback.length + 1]), icon: "󰕾" }]);
        if (left.length === 0) { own(); return; }
        ShellState.askPick(I18n.t("CHANNELS_PLAYBACK"), left.map(k => ({ value: k, label: I18n.t(Channels.kinds[k].name), hint: I18n.t("AUTO") })).concat([{ value: "", label: I18n.t("CHANNEL_CUSTOM") }]), "-",
            k => k === "" ? own() : Channels.addKinds([k]));
    }
    function switchAuto(ch: var): void {
        if (Channels.autoOf(ch) !== "") { Channels.edit(ch.id, { auto: "" }); return; }
        if (Channels.kinds[ch.kind]) { Channels.edit(ch.id, { auto: ch.kind }); return; }
        ShellState.askPick(ch.name, Object.keys(Channels.kinds).filter(k => k !== "system" || !Channels.autoChannels.system)
            .map(k => ({ value: k, label: I18n.t(Channels.kinds[k].name) })), "", k => Channels.edit(ch.id, { auto: k }));
    }
    // Recording channels can be chosen as outputs of playback channels, like the PC's devices
    readonly property var recordingOutputs: Channels.recording.map(r => ({
        name: "prisme." + Channels.recBus(r.id), description: r.name, nickname: "", properties: {}, recording: true
    }))
    readonly property var allOutputs: root.outputs.concat(recordingOutputs)
    function pool(kind: string): var { return kind === "outputs" ? root.allOutputs : root.inputs; }
    function addDevice(ch: var, kind: string): void {
        const left = root.pool(kind).filter(n => !(ch[kind] ?? []).includes(n.name));
        ShellState.askPick(ch.name, left.map(n => ({ value: n.name, label: root.nameOf(n), hint: n.recording ? I18n.t("CHANNELS_RECORDING") : "" })), "",
            name => Channels.edit(ch.id, { [kind]: (ch[kind] ?? []).concat([name]) }));
    }
    // A device that is not plugged in keeps its place
    function devices(ch: var, kind: string): var {
        const nodes = root.pool(kind);
        return (ch[kind] ?? []).map(name => {
            const n = nodes.find(x => x.name === name);
            return { key: name, name: n ? root.nameOf(n) : name.split(".").pop().replace(/_+/g, " "), missing: !n };
        });
    }

    component Round: MouseArea {
        id: round
        property string icon: ""
        width: 26
        height: 26
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        opacity: enabled ? 1 : 0.35
        Rectangle { anchors.fill: parent; radius: 13; color: round.containsMouse ? Theme.accentSoftOn(QsWindow.window?.screen?.name ?? "") : Theme.surfaceHi }
        Text { anchors.centerIn: parent; text: round.icon; color: round.containsMouse ? Theme.accentOn(QsWindow.window?.screen?.name ?? "") : Theme.fg; font.family: Theme.iconFont; font.pixelSize: 15 }
    }

    // A Wave Link-like strip: a rounded card inside the category card
    component ChannelBox: Item {
        id: box
        default property alias rows: inner.data
        width: parent.width
        implicitHeight: inner.implicitHeight + 34
        height: implicitHeight
        Rectangle {
            width: parent.width
            height: inner.implicitHeight + 24
            radius: 14
            color: Theme.surfaceHi
            border.width: 1
            border.color: Theme.border
        }
        Column {
            id: inner
            x: 12
            y: 12
            width: parent.width - 24
            spacing: 2
        }
    }

    // Applications row of a playback channel: a + button with the count opens the applications window
    component AppsRow: Item {
        id: row
        property var ch: null
        readonly property var items: Channels.appsOf(row.ch?.id ?? "")
        readonly property string names: items.map(a => a.name).join(", ")
        width: parent.width
        height: 38

        Text { y: 9; text: "󰀻"; color: Theme.accentOn(QsWindow.window?.screen?.name ?? ""); font.family: Theme.iconFont; font.pixelSize: 17 }
        Text { x: 40; y: 10; width: 146; text: I18n.t("APPS"); color: Theme.fgDim; elide: Text.ElideRight; font.family: Theme.font; font.pixelSize: Theme.fontSize - 1 }
        Row {
            x: 190
            y: 5
            width: row.width - 190
            height: 28
            spacing: 8

            MouseArea {
                id: appsButton
                width: btnRow.implicitWidth + 20
                height: 28
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: ShellState.openChannelApps(row.ch.id)
                Rectangle {
                    anchors.fill: parent
                    radius: height / 2
                    color: Theme.accentSoftOn(QsWindow.window?.screen?.name ?? "")
                    border.width: 1
                    border.color: appsButton.containsMouse ? Theme.accentOn(QsWindow.window?.screen?.name ?? "") : Theme.accentLineOn(QsWindow.window?.screen?.name ?? "")
                    Behavior on border.color { ColorAnimation { duration: Animations.fast } }
                }
                Row {
                    id: btnRow
                    anchors.centerIn: parent
                    spacing: 6
                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        width: 18
                        height: 18
                        radius: 9
                        color: Theme.accentOn(QsWindow.window?.screen?.name ?? "")
                        Text {
                            anchors.centerIn: parent
                            text: "󰐕"
                            color: Theme.accentInk
                            font.family: Theme.iconFont
                            font.pixelSize: 10
                        }
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: row.items.length
                        color: Theme.accentOn(QsWindow.window?.screen?.name ?? "")
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSize
                        font.weight: Font.DemiBold
                    }
                }
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                width: Math.max(0, parent.width - appsButton.width - parent.spacing)
                text: row.names
                visible: text !== ""
                elide: Text.ElideRight
                color: Theme.fgDim
                font.family: Theme.font
                font.pixelSize: Theme.fontSize - 1
            }
        }
    }

    // A list with a minus on each and a plus at the end
    component Picks: Item {
        id: picks
        property string icon: ""
        property string label: ""
        property string none: ""
        property var items: []
        property bool more: true
        signal add()
        signal take(string key)
        width: parent.width
        height: Math.max(36, flow.height + 8)
        Text { y: 9; text: picks.icon; color: Theme.accentOn(QsWindow.window?.screen?.name ?? ""); font.family: Theme.iconFont; font.pixelSize: 17 }
        Text { x: 40; y: 10; width: 146; text: picks.label; color: Theme.fgDim; elide: Text.ElideRight; font.family: Theme.font; font.pixelSize: Theme.fontSize - 1 }
        Flow {
            id: flow
            x: 190
            y: 5
            width: parent.width - 190
            spacing: 6
            Text {
                visible: picks.items.length === 0 && picks.none !== ""
                height: 26
                verticalAlignment: Text.AlignVCenter
                rightPadding: 4
                text: picks.none
                color: Theme.fgDim
                font.family: Theme.font
                font.pixelSize: Theme.fontSize - 1
            }
            Repeater {
                model: picks.items
                delegate: Rectangle {
                    id: chip
                    required property var modelData
                    width: Math.min(chipText.implicitWidth, 240) + 42
                    height: 26
                    radius: 13
                    color: Theme.surface
                    opacity: modelData.missing ? 0.5 : 1
                    Text {
                        id: chipText
                        x: 12
                        width: Math.min(implicitWidth, 240)
                        anchors.verticalCenter: parent.verticalCenter
                        text: chip.modelData.name
                        elide: Text.ElideRight
                        color: Theme.fg
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSize - 1
                    }
                    Round { anchors.right: parent.right; icon: "󰍴"; onClicked: picks.take(chip.modelData.key) }
                }
            }
            Round { icon: "󰐕"; enabled: picks.more; onClicked: picks.add() }
        }
    }

    component Volume: Row {
        id: line
        property var node: null
        property string icon: ""
        property string label: ""
        readonly property bool muted: node?.audio?.muted ?? false
        width: parent.width
        height: 34
        spacing: 10
        enabled: node !== null
        opacity: node ? 1 : 0.45

        MouseArea {
            width: 30
            height: parent.height
            cursorShape: Qt.PointingHandCursor
            onClicked: line.node.audio.muted = !line.muted
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: line.muted ? "󰝟" : line.icon
                color: line.muted ? Theme.fgDim : Theme.accentOn(QsWindow.window?.screen?.name ?? "")
                font.family: Theme.iconFont
                font.pixelSize: 17
            }
        }
        Text {
            width: 150
            anchors.verticalCenter: parent.verticalCenter
            text: line.label
            color: Theme.fgDim
            elide: Text.ElideRight
            font.family: Theme.font
            font.pixelSize: Theme.fontSize - 1
        }
        Slider {
            width: line.width - 30 - 150 - 48 - 30
            anchors.verticalCenter: parent.verticalCenter
            value: line.node?.audio?.volume ?? 0
            dimmed: line.muted
            onMoved: v => { if (line.node?.audio) line.node.audio.volume = v; }
        }
        Text {
            width: 48
            anchors.verticalCenter: parent.verticalCenter
            horizontalAlignment: Text.AlignRight
            text: Math.round((line.node?.audio?.volume ?? 0) * 100) + "%"
            color: Theme.fg
            font.family: Theme.font
            font.pixelSize: Theme.fontSize
        }
    }

    // Master switch, always there: virtual channels start off on a new PC
    CcCard {
        width: root.width
        title: I18n.t("CHANNELS")
        hint: I18n.t("CHANNELS_HINT") + (Channels.on ? "\n" + I18n.t("CHANNEL_AUTO_HINT_X", [I18n.t("SYSTEM")]) + "\n" + I18n.t("CHANNEL_INPUTS_HINT") : "")
        CcRow {
            icon: "󰺢"
            label: I18n.t("CHANNELS_VIRTUAL")
            hint: Channels.on ? "" : I18n.t("CHANNELS_OFF_HINT")
            separator: false
            Toggle { checked: Channels.on; onToggled: Channels.turn(!Channels.on) }
        }
    }

    // ---- Playback: virtual outputs for the applications
    CcCard {
        width: root.width
        visible: Channels.on
        title: I18n.t("CHANNELS_PLAYBACK")
        hint: I18n.t("CHANNELS_PLAYBACK_HINT")

        Repeater {
            model: Channels.playback
            delegate: ChannelBox {
                id: channel
                required property var modelData
                readonly property var ch: modelData
                readonly property bool naming: root.renaming === ch.id
                width: parent.width

                Item {
                    width: parent.width
                    height: 44
                    Text { anchors.verticalCenter: parent.verticalCenter; text: channel.ch.icon ?? "󰕾"; color: Theme.accentOn(QsWindow.window?.screen?.name ?? ""); font.family: Theme.iconFont; font.pixelSize: 19 }
                    // A click on the name changes it
                    Text {
                        id: nameText
                        x: 40
                        visible: !channel.naming
                        anchors.verticalCenter: parent.verticalCenter
                        width: Math.min(implicitWidth, parent.width - 100 - autoChip.width - (defaultTag.visible ? defaultTag.width + 10 : 0))
                        text: channel.ch.name
                        elide: Text.ElideRight
                        color: Theme.fg
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSize + 1
                        font.weight: Font.DemiBold
                        MouseArea { anchors.fill: parent; cursorShape: Qt.IBeamCursor; onClicked: root.renaming = channel.ch.id }
                    }
                    // Where the apps go that have no other channel
                    Text {
                        id: defaultTag
                        visible: !channel.naming && Channels.autoChannels.system === channel.ch.id
                        anchors.left: nameText.right
                        anchors.leftMargin: 6
                        anchors.baseline: nameText.baseline
                        text: "(" + I18n.t("DEFAULT").toLowerCase() + ")"
                        color: Theme.fgDim
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSize
                    }
                    CcField {
                        x: 28
                        visible: channel.naming
                        anchors.verticalCenter: parent.verticalCenter
                        onVisibleChanged: if (visible) { text = channel.ch.name; input.forceActiveFocus(); input.selectAll(); }
                        onAccepted: t => { root.renaming = ""; if (t.trim() !== "" && t.trim() !== channel.ch.name) Channels.edit(channel.ch.id, { name: t.trim() }); }
                    }
                    // Auto mode: the apps of this kind come by themselves
                    MouseArea {
                        id: autoChip
                        readonly property string kind: Channels.autoOf(channel.ch)
                        visible: !channel.naming
                        enabled: !Channels.isSystem(channel.ch)
                        anchors.right: parent.right
                        anchors.rightMargin: 36
                        anchors.verticalCenter: parent.verticalCenter
                        width: autoText.implicitWidth + 24
                        height: 26
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.switchAuto(channel.ch)
                        Rectangle { anchors.fill: parent; radius: 13; color: autoChip.kind !== "" ? Theme.accentSoftOn(QsWindow.window?.screen?.name ?? "") : Theme.surface; opacity: autoChip.containsMouse ? 0.8 : 1 }
                        Text {
                            id: autoText
                            anchors.centerIn: parent
                            readonly property string kindName: autoChip.kind !== "" ? I18n.t(Channels.kinds[autoChip.kind].name) : ""
                            text: kindName !== "" && kindName !== channel.ch.name ? I18n.t("AUTO_X", [kindName]) : I18n.t("AUTO")
                            color: autoChip.kind !== "" ? Theme.accentOn(QsWindow.window?.screen?.name ?? "") : Theme.fgDim
                            font.family: Theme.font
                            font.pixelSize: Theme.fontSize - 1
                        }
                    }
                    Round {
                        visible: !Channels.isSystem(channel.ch)
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        icon: "󰍴"
                        onClicked: ShellState.askConfirm(I18n.t("CHANNEL_DELETE_ASK_X", [channel.ch.name]), I18n.t("CHANNEL_DELETE_HINT"), I18n.t("DELETE"), () => Channels.remove(channel.ch.id))
                    }
                }
                // What is playing in the channel
                Rectangle {
                    width: parent.width
                    height: 4
                    radius: 2
                    color: Theme.surface
                    PwNodePeakMonitor { id: peak; node: Channels.node(channel.ch.id); enabled: root.pageActive && node !== null }
                    Rectangle {
                        height: parent.height
                        width: parent.width * Math.min(1, peak.peak ?? 0)
                        radius: 2
                        color: Theme.accentOn(QsWindow.window?.screen?.name ?? "")
                        Behavior on width { NumberAnimation { duration: 80 } }
                    }
                }
                AppsRow { ch: channel.ch }
                Picks {
                    icon: "󰓃"
                    label: I18n.t("CHANNEL_OUTPUTS")
                    none: I18n.t("CHANNEL_USUAL_OUTPUT")
                    items: root.devices(channel.ch, "outputs")
                    more: root.allOutputs.some(n => !(channel.ch.outputs ?? []).includes(n.name))
                    onAdd: root.addDevice(channel.ch, "outputs")
                    onTake: key => Channels.edit(channel.ch.id, { outputs: channel.ch.outputs.filter(n => n !== key) })
                }
                Volume { node: Channels.node(channel.ch.id + ".listen"); icon: "󰋋"; label: I18n.t("CHANNEL_HEARD") }
                // One level per recording channel (Stream, ...) not already chosen as an output
                Repeater {
                    model: Channels.recording.filter(r => !(channel.ch.outputs ?? []).includes("prisme." + Channels.recBus(r.id)))
                    delegate: Volume {
                        required property var modelData
                        node: Channels.node(Channels.streamNode(channel.ch.id, modelData.id))
                        icon: modelData.icon ?? "󰐻"
                        label: modelData.name
                    }
                }
            }
        }

        Item {
            width: parent.width
            height: 46
            Round {
                anchors.centerIn: parent
                width: 60
                icon: "󰐕"
                onClicked: root.addChannel()
            }
        }
    }

    // ---- Recording: virtual microphones (Stream by default) and the playback bus of their mix
    CcCard {
        width: root.width
        visible: Channels.on
        title: I18n.t("CHANNELS_RECORDING")
        hint: I18n.t("CHANNELS_RECORDING_HINT")

        Repeater {
            model: Channels.recording
            delegate: ChannelBox {
                id: recording
                required property var modelData
                readonly property var ch: modelData
                readonly property bool naming: root.renaming === ch.id
                width: parent.width

                Item {
                    width: parent.width
                    height: 44
                    Text { anchors.verticalCenter: parent.verticalCenter; text: recording.ch.icon ?? "󰐻"; color: Theme.accentOn(QsWindow.window?.screen?.name ?? ""); font.family: Theme.iconFont; font.pixelSize: 19 }
                    Text {
                        id: recName
                        x: 40
                        visible: !recording.naming
                        anchors.verticalCenter: parent.verticalCenter
                        width: Math.min(implicitWidth, parent.width - 78)
                        text: recording.ch.name
                        elide: Text.ElideRight
                        color: Theme.fg
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSize + 1
                        font.weight: Font.DemiBold
                        MouseArea { anchors.fill: parent; cursorShape: Qt.IBeamCursor; onClicked: root.renaming = recording.ch.id }
                    }
                    CcField {
                        x: 28
                        visible: recording.naming
                        anchors.verticalCenter: parent.verticalCenter
                        onVisibleChanged: if (visible) { text = recording.ch.name; input.forceActiveFocus(); input.selectAll(); }
                        onAccepted: t => { root.renaming = ""; if (t.trim() !== "" && t.trim() !== recording.ch.name) Channels.edit(recording.ch.id, { name: t.trim() }); }
                    }
                    Round {
                        visible: Channels.recording.length > 1
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        icon: "󰍴"
                        onClicked: ShellState.askConfirm(I18n.t("CHANNEL_DELETE_ASK_X", [recording.ch.name]), I18n.t("MIX_DELETE_HINT"), I18n.t("DELETE"), () => Channels.remove(recording.ch.id))
                    }
                }
                Rectangle {
                    width: parent.width
                    height: 4
                    radius: 2
                    color: Theme.surface
                    PwNodePeakMonitor { id: recPeak; node: Channels.node(Channels.recBus(recording.ch.id)); enabled: root.pageActive && node !== null }
                    Rectangle {
                        height: parent.height
                        width: parent.width * Math.min(1, recPeak.peak ?? 0)
                        radius: 2
                        color: Theme.accentOn(QsWindow.window?.screen?.name ?? "")
                        Behavior on width { NumberAnimation { duration: 80 } }
                    }
                }
                Picks {
                    icon: "󰍬"
                    label: I18n.t("CHANNEL_INPUTS")
                    none: recording.ch.id === Channels.micChannel && !root.inputs.some(n => Channels.recording.some(c => (c.inputs ?? []).includes(n.name))) ? I18n.t("CHANNEL_USUAL_INPUT") : ""
                    items: root.devices(recording.ch, "inputs")
                    more: root.inputs.some(n => !(recording.ch.inputs ?? []).includes(n.name))
                    onAdd: root.addDevice(recording.ch, "inputs")
                    onTake: key => Channels.edit(recording.ch.id, { inputs: recording.ch.inputs.filter(n => n !== key) })
                }
                Text {
                    width: parent.width
                    topPadding: 4
                    wrapMode: Text.WordWrap
                    text: I18n.t("MIX_HINT_X", [recording.ch.name])
                    color: Theme.fgDim
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSize - 2
                }
            }
        }

        Item {
            width: parent.width
            height: 46
            Round {
                anchors.centerIn: parent
                width: 60
                icon: "󰐕"
                onClicked: Channels.addRecording()
            }
        }
    }
}
