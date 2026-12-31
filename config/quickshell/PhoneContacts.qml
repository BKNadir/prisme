import QtQuick
import Quickshell

// The phone's contacts: a click writes to the person, two buttons write or call.
Item {
    id: root
    signal write(string name, string number)

    readonly property var contacts: Phone.topics.contacts ?? []
    readonly property string query: search.text.trim().toLowerCase()
    readonly property var shown: {
        if (query === "") return contacts;
        const digits = query.replace(/\D/g, "");
        return contacts.filter(c => c.name.toLowerCase().includes(query)
            || (digits !== "" && c.numbers.some(n => n.replace(/\D/g, "").includes(digits))));
    }

    function call(name: string, number: string): void {
        if (number === "") return;
        if (!Phone.canCall) {
            Phone.tell(I18n.t("CALL"), I18n.t("CALL_UNAVAILABLE"));
            return;
        }
        ShellState.confirm = {
            title: I18n.t("CALL_X_ASK", [name || number]),
            text: number,
            button: I18n.t("CALL"),
            action: () => Phone.run("call.dial", number)
        };
    }

    CcField {
        id: search
        anchors { left: parent.left; right: parent.right; top: parent.top }
        placeholder: I18n.t("CONTACT_OR_NBR")
    }

    ListView {
        anchors { left: parent.left; right: parent.right; top: search.bottom; topMargin: 8; bottom: parent.bottom }
        clip: true
        spacing: 2
        boundsBehavior: Flickable.StopAtBounds
        model: root.shown
        delegate: Item {
            id: row
            required property var modelData
            readonly property string number: (modelData.numbers ?? [])[0] ?? ""
            readonly property string title: modelData.name || number
            width: ListView.view.width
            height: 54

            Rectangle {
                anchors.fill: parent
                radius: Theme.radius
                color: Theme.surfaceHi
                opacity: hover.containsMouse || messageBtn.containsMouse || callBtn.containsMouse ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: Animations.fast } }
            }
            MouseArea {
                id: hover
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: if (row.number !== "") root.write(row.title, row.number)
            }
            PhonePicture {
                id: pic
                x: 8
                anchors.verticalCenter: parent.verticalCenter
                source: row.modelData.image ?? ""
                corner: 17
            }
            Column {
                anchors { left: pic.right; leftMargin: 10; right: buttons.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
                spacing: 1
                Text {
                    width: parent.width
                    elide: Text.ElideRight
                    textFormat: Text.PlainText
                    text: row.title
                    color: Theme.fg
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSize
                }
                Text {
                    width: parent.width
                    visible: text !== ""
                    elide: Text.ElideRight
                    textFormat: Text.PlainText
                    text: (row.modelData.numbers ?? []).join(", ")
                    color: Theme.fgDim
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSize - 2
                }
            }
            Row {
                id: buttons
                anchors { right: parent.right; rightMargin: 6; verticalCenter: parent.verticalCenter }
                spacing: 2
                BarItem {
                    id: messageBtn
                    icon: "󰍡"
                    iconColor: Theme.accentOn(QsWindow.window?.screen?.name ?? "")
                    onClicked: if (row.number !== "") root.write(row.title, row.number)
                }
                BarItem {
                    id: callBtn
                    icon: "󰏲"
                    opacity: Phone.canCall ? 1 : 0.35
                    iconColor: Theme.accentOn(QsWindow.window?.screen?.name ?? "")
                    onClicked: root.call(row.title, row.number)
                }
            }
        }
    }

    Text {
        anchors.centerIn: parent
        visible: root.contacts.length === 0
        text: I18n.t("NO_CONTACTS")
        color: Theme.fgDim
        font.family: Theme.font
        font.pixelSize: Theme.fontSize
    }
}
