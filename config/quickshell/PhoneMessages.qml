import QtQuick
import Quickshell

// The phone's messages: the conversations, then the opened one with its answer field.
Item {
    id: root
    property var conversation: null     // { id, name, numbers }
    readonly property var thread: Phone.topics.thread?.id === conversation?.id ? Phone.topics.thread : null
    readonly property bool newRecipient: conversation !== null && !conversation.id && (conversation.numbers ?? []).length === 0
    property bool composing: false
    // Contacts that match what is typed as a recipient
    readonly property var matches: {
        const q = (recipient.text ?? "").trim().toLowerCase();
        if (q === "" || !root.newRecipient) return [];
        const digits = q.replace(/\D/g, ""), out = [];
        for (const c of Phone.topics.contacts ?? [])
            for (const n of c.numbers)
                if (c.name.toLowerCase().includes(q) || (digits !== "" && n.replace(/\D/g, "").includes(digits)))
                    out.push({ name: c.name, number: n });
        return out.slice(0, 6);
    }

    function open(target: var): void {
        root.composing = false;
        root.conversation = target;
        Phone.run("messages.open", target.id ?? null);
        if ((target.unread ?? 0) > 0) Phone.run("messages.read", target.id);
        field.input.forceActiveFocus();
    }
    function startNew(): void {
        root.composing = true;
        root.conversation = { name: "", numbers: [] };
        recipient.text = "";
        recipient.input.forceActiveFocus();
    }
    function chooseRecipient(name: string, number: string): void {
        root.composing = false;
        root.conversation = { name: name || number, numbers: [number] };
        Phone.run("messages.open", null);
        field.input.forceActiveFocus();
    }
    function useRecipient(text: string): void {
        const typed = text.trim();
        if (typed === "") return;
        if (/^\+?[\d\s().\/*#-]+$/.test(typed)) {
            const clean = typed.replace(/[^\d+*#]/g, "");
            const known = (Phone.topics.contacts ?? []).find(c => c.numbers.some(n => Phone.sameNumber(n, clean)));
            root.chooseRecipient(known?.name || clean, clean);
        } else if (root.matches.length > 0) {
            root.chooseRecipient(root.matches[0].name, root.matches[0].number);
        }
    }
    function call(): void {
        const number = (root.conversation?.numbers ?? [])[0];
        if (!number || !Phone.canCall) return;
        ShellState.confirm = {
            title: I18n.t("CALL_X_ASK", [root.conversation.name || number]),
            text: number,
            button: I18n.t("CALL"),
            action: () => Phone.run("call.dial", number)
        };
    }
    // Writes to a number, in its conversation when there is one.
    function write(name: string, number: string): void {
        const known = (Phone.topics.conversations ?? []).find(c => c.numbers.length === 1 && Phone.sameNumber(c.numbers[0], number));
        root.open(known ?? { name: name, numbers: [number] });
    }

    Component.onDestruction: Phone.run("messages.open", null)

    // New message to a recipient who is not in the list yet
    BarItem {
        id: newMsg
        anchors { right: parent.right; top: parent.top }
        visible: root.conversation === null
        icon: "󰎟"
        onClicked: root.startNew()
    }
    Text {
        visible: root.conversation === null
        anchors { left: parent.left; top: parent.top; right: newMsg.left; verticalCenter: newMsg.verticalCenter }
        elide: Text.ElideRight
        text: I18n.t("NEW_MESSAGE")
        color: Theme.fgDim
        font.family: Theme.font
        font.pixelSize: Theme.fontSize - 2
    }
    ListView {
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom; top: newMsg.bottom; topMargin: 4 }
        visible: root.conversation === null
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        model: Phone.topics.conversations ?? []
        delegate: PhoneEntry {
            required property var modelData
            width: ListView.view.width
            source: modelData.image ?? ""
            title: modelData.name
            subtitle: (modelData.mine ? I18n.t("MSG_YOU_X", [modelData.text]) : modelData.text) || I18n.t("MSG_IMAGE")
            trailing: Phone.when(modelData.time)
            badge: modelData.unread
            strong: modelData.unread > 0
            onClicked: root.open(modelData)
        }
    }

    Item {
        anchors.fill: parent
        visible: root.conversation !== null

        BarItem {
            id: back
            icon: "󰁍"
            onClicked: { root.conversation = null; Phone.run("messages.open", null); }
        }
        // Recipient field for a new conversation
        CcField {
            id: recipient
            anchors { left: back.right; right: callBtn.visible ? callBtn.left : parent.right; leftMargin: 8; rightMargin: 8; verticalCenter: back.verticalCenter }
            visible: root.newRecipient
            placeholder: I18n.t("MSG_RECIPIENT")
            onAccepted: text => root.useRecipient(text)
        }
        Text {
            anchors { left: back.right; right: callBtn.visible ? callBtn.left : parent.right; leftMargin: 8; rightMargin: 8; verticalCenter: back.verticalCenter }
            visible: !root.newRecipient
            elide: Text.ElideRight
            textFormat: Text.PlainText
            text: root.conversation?.name ?? ""
            color: Theme.fg
            font.family: Theme.font
            font.pixelSize: Theme.fontSize + 1
            font.weight: Font.DemiBold
        }
        // Call the person of the conversation
        BarItem {
            id: callBtn
            anchors { right: parent.right; verticalCenter: back.verticalCenter }
            visible: !root.newRecipient && Phone.canCall && (root.conversation?.numbers ?? []).length > 0
            icon: "󰏲"
            iconColor: Theme.accentOn(QsWindow.window?.screen?.name ?? "")
            onClicked: root.call()
        }
        // Matches while the recipient is being typed
        ListView {
            anchors { left: parent.left; right: parent.right; top: back.bottom; topMargin: 6 }
            visible: root.newRecipient && root.matches.length > 0
            height: visible ? Math.min(220, root.matches.length * 50) : 0
            clip: true
            model: root.matches
            z: 3
            delegate: PhoneEntry {
                required property var modelData
                width: ListView.view.width
                title: modelData.name
                subtitle: modelData.number
                onClicked: root.chooseRecipient(modelData.name, modelData.number)
            }
        }

        // Newest at the bottom, so the view starts there.
        ListView {
            visible: !root.newRecipient
            anchors { left: parent.left; right: parent.right; top: back.bottom; bottom: field.top; topMargin: 6; bottomMargin: 8 }
            clip: true
            spacing: 6
            verticalLayoutDirection: ListView.BottomToTop
            boundsBehavior: Flickable.StopAtBounds
            model: (root.thread?.messages ?? []).slice().reverse()
            delegate: Item {
                id: message
                required property var modelData
                width: ListView.view.width
                height: bubble.height + (time.visible ? time.height + 2 : 0)

                Rectangle {
                    id: bubble
                    anchors.right: message.modelData.mine ? parent.right : undefined
                    width: Math.min(message.width * 0.8, Math.max(body.implicitWidth, pictures.visible ? 200 : 0) + 24)
                    height: content.height + 16
                    radius: Theme.radius
                    color: message.modelData.mine ? Theme.accentSoftOn(QsWindow.window?.screen?.name ?? "") : Theme.surface

                    Column {
                        id: content
                        x: 12
                        y: 8
                        width: parent.width - 24
                        spacing: 6
                        Column {
                            id: pictures
                            visible: message.modelData.images.length > 0
                            width: parent.width
                            Repeater {
                                model: message.modelData.images.filter(i => i)
                                Image {
                                    required property string modelData
                                    width: parent.width
                                    source: "file://" + modelData
                                    sourceSize.width: 500
                                    fillMode: Image.PreserveAspectFit
                                    asynchronous: true
                                }
                            }
                        }
                        TextEdit {
                            id: body
                            visible: text !== ""
                            width: message.width * 0.8 - 24
                            readOnly: true
                            selectByMouse: true
                            textFormat: TextEdit.PlainText
                            wrapMode: TextEdit.Wrap
                            text: message.modelData.text
                            color: Theme.fg
                            selectionColor: Theme.accentOn(QsWindow.window?.screen?.name ?? "")
                            font.family: Theme.font
                            font.pixelSize: Theme.fontSize
                        }
                    }
                }
                Text {
                    id: time
                    anchors.top: bubble.bottom
                    anchors.topMargin: 2
                    anchors.right: message.modelData.mine ? parent.right : undefined
                    leftPadding: 8
                    rightPadding: 8
                    text: message.modelData.failed ? I18n.t("MSG_NOT_SENT") : Phone.when(message.modelData.time)
                    color: message.modelData.failed ? Theme.bad : Theme.fgDim
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSize - 4
                }
            }
        }

        CcField {
            id: field
            property bool sending: false
            visible: !root.newRecipient
            anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
            enabled: !sending
            opacity: sending ? 0.5 : 1
            placeholder: sending ? I18n.t("MSG_SENDING") : I18n.t("MSG_WRITE")
            onAccepted: message => {
                if (message.trim() === "") return;
                sending = true;
                Phone.run("messages.send", { thread: root.conversation.id ?? null, to: root.conversation.numbers, text: message }, reason => {
                    field.sending = false;
                    if (reason === "") field.text = "";     // kept when it failed
                });
            }
            Connections {
                target: Phone
                function onOnlineChanged() { field.sending = false; }
            }
        }
    }
}
