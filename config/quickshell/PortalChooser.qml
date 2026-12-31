import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland

// File chooser of the xdg-desktop-portal (Save As / Open), derived from the file manager:
// same sidebar, path bar, icons and selection. Opened by bin/qs-portal through the "portal" IPC.
PanelWindow {
    id: win

    readonly property bool open: ShellState.portalPick !== null
    readonly property string helper: Quickshell.env("HOME") + "/.local/bin/qs-files"
    readonly property string portalHelper: Quickshell.env("HOME") + "/.local/bin/qs-portal"
    readonly property string homeUri: Quickshell.env("HOME") !== "" ? "file://" + Quickshell.env("HOME") : "file:///"
    readonly property bool saveMode: (req.mode ?? "") === "save"
    readonly property bool directoryMode: !!req.directory
    readonly property bool multiple: !!req.multiple
    readonly property string titleText: (req.title ?? "") !== "" ? req.title : (saveMode ? I18n.t("SAVE") : I18n.t("OPEN_BTN"))
    readonly property string acceptText: (req.accept ?? "") !== "" ? req.accept : (saveMode ? I18n.t("SAVE") : I18n.t("OPEN_BTN"))

    property var req: ({})
    property string reqId: ""
    property var places: []
    property string uri: ""
    property string parentUri: ""
    property var entries: []
    property var selected: []
    property string filename: ""
    property string problem: ""
    property var confirmReq: null
    property bool newFolderOpen: false
    property string newFolderName: ""

    visible: open || backdrop.opacity > 0.01
    screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    WlrLayershell.namespace: "qs-portal-chooser"

    onOpenChanged: if (open) win.begin()
    Connections {
        target: ShellState
        function onPortalPickChanged() { if (ShellState.portalPick) win.begin(); }
    }
    function begin(): void {
        if (!ShellState.portalPick) return;
        const id = ShellState.portalPick.id ?? "";
        if (reqId !== "" && reqId !== id) sendReply(reqId, 1, []);
        reqId = id;
        req = {};
        entries = [];
        selected = [];
        problem = "";
        filename = "";
        nameField.text = "";
        confirmReq = null;
        newFolderOpen = false;
        placesCmd.run([helper, "places"]);
        requestCmd.run([portalHelper, "request", reqId]);
        focusTimer.restart();
    }
    Timer { id: focusTimer; interval: 80; onTriggered: saveMode ? nameField.input.forceActiveFocus() : card.forceActiveFocus() }

    function go(target: string): void {
        if (target === "") target = homeUri;
        uri = target;
        selected = [];
        problem = "";
        listCmd.run([helper, "list", target, "--hidden"]);
    }
    function parentOf(target: string): string {
        if (!target || target === "file:///" || target === homeUri) return "";
        return target.replace(/\/+$/, "").replace(/\/[^\/]*$/, "") + "/";
    }
    function goUp(): void { if (parentUri !== "" && parentUri !== uri) go(parentUri); }
    function plain(uriText: string): string {
        if (!uriText) return "";
        if (uriText.startsWith("file://")) {
            try { return decodeURIComponent(uriText.slice("file://".length)) || "/"; } catch (e) { return uriText.slice(7); }
        }
        return uriText;
    }
    function joinUri(folder: string, name: string): string {
        const base = folder.replace(/\/+$/, "");
        return base + "/" + encodeURIComponent(name);
    }
    function sendReply(id: string, response: int, uris: var): void {
        const args = [portalHelper, "reply", id, String(response)];
        for (const u of (uris ?? [])) args.push(u);
        Quickshell.execDetached(args);
    }
    function answer(response: int, uris: var): void {
        const id = reqId;
        reqId = "";
        ShellState.portalPick = null;
        sendReply(id, response, uris);
    }
    function cancel(): void { answer(1, []); }
    function finish(): void {
        let uris = [];
        if (saveMode) {
            const name = filename.trim();
            if (name === "" || name === "." || name === ".." || name.includes("/")) return;
            const folder = uri || homeUri;
            const dest = joinUri(folder, name);
            if (entries.some(e => e.name === name)) {
                confirmReq = {
                    title: I18n.t("ERR_EXISTS"), text: name, button: I18n.t("REPLACE"), safe: true,
                    action: () => { const id = win.reqId; win.reqId = ""; ShellState.portalPick = null; win.sendReply(id, 0, [dest]); }
                };
                return;
            }
            uris = [dest];
        } else if (directoryMode) {
            uris = [uri || homeUri];
        } else if (selected.length > 0) {
            uris = selected.slice();
        } else if (filename !== "") {
            const hit = entries.find(e => !e.isDir && e.name === filename);
            if (hit) uris = [hit.uri];
        }
        if (uris.length === 0) return;
        answer(0, multiple && !saveMode && !directoryMode ? uris : [uris[0]]);
    }
    function openRow(e): void {
        if (!e) return;
        if (e.isDir) { go(e.uri); return; }
        if (saveMode) { filename = e.name; nameField.text = e.name; nameField.input.forceActiveFocus(); }
        else if (selected.length > 0) finish();
        else answer(0, [e.uri]);
    }
    function createFolder(): void {
        const name = newFolderName.trim();
        if (name === "" || name.includes("/")) return;
        newFolderName = "";
        newFolderOpen = false;
        mkdirCmd.run([helper, "mkdir", uri || homeUri, name]);
    }

    Cmd {
        id: requestCmd
        onDone: out => {
            let r;
            try { r = JSON.parse(out); } catch (e) { win.problem = I18n.t("ERR_FILES_BAD_ANSWER"); return; }
            win.req = r;
            win.reqId = r.id ?? win.reqId;
            win.filename = r.current_name ?? "";
            nameField.text = win.filename;
            win.go(r.current_folder || win.homeUri);
        }
    }
    Cmd {
        id: placesCmd
        onDone: out => {
            try {
                const found = JSON.parse(out);
                win.places = [...found.places.filter(p => p.id !== "trash" && p.id !== "root"),
                              ...found.mounts.map(m => ({ id: "mount", label: m.label, uri: m.uri }))]
                             .filter(p => (p.uri ?? "").startsWith("file://"));
            } catch (e) { win.places = []; }
        }
    }
    Cmd {
        id: listCmd
        onDone: out => {
            let found;
            try { found = JSON.parse(out); } catch (e) { return; }
            if (!found.ok) { win.problem = I18n.t(found.error ?? "ERR_FOLDER_OPEN"); return; }
            win.uri = found.uri ?? win.uri;
            win.parentUri = found.parent ?? win.parentOf(win.uri);
            win.entries = found.entries ?? [];
            win.selected = [];
        }
    }
    Cmd { id: mkdirCmd; onDone: out => win.go(win.uri) }

    Rectangle {
        id: backdrop
        anchors.fill: parent
        color: "#000000"
        opacity: win.open ? 0.5 : 0
        Behavior on opacity { NumberAnimation { duration: Animations.med } }
        MouseArea { anchors.fill: parent; enabled: win.open; onClicked: win.cancel() }
    }

    Glass {
        id: card
        strong: true
        anchors.centerIn: parent
        width: Math.min(parent.width - 48, 1040)
        height: Math.min(parent.height - 72, 700)
        opacity: win.open ? 1 : 0
        scale: win.open ? 1 : 0.97
        Behavior on opacity { NumberAnimation { duration: Animations.med; easing.type: Easing.OutCubic } }
        Behavior on scale { NumberAnimation { duration: Animations.med; easing.type: Easing.OutCubic } }
        LayoutMirroring.enabled: I18n.rtl
        LayoutMirroring.childrenInherit: true
        MouseArea { anchors.fill: parent }
        focus: !win.saveMode

        Keys.onPressed: event => {
            if (win.confirmReq) {
                if (event.key === Qt.Key_Escape) { win.confirmReq = null; event.accepted = true; }
                else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) { const a = win.confirmReq.action; win.confirmReq = null; if (a) a(); event.accepted = true; }
                return;
            }
            if (event.key === Qt.Key_Escape) { win.cancel(); event.accepted = true; }
            else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) { win.finish(); event.accepted = true; }
            else if (!win.saveMode && listKey(event)) event.accepted = true;
            else event.accepted = false;
        }
        function listKey(event): bool {
            if (event.key === Qt.Key_Up) { list.moveTo(list.cursor - 1, event.modifiers); return true; }
            if (event.key === Qt.Key_Down) { list.moveTo(list.cursor + 1, event.modifiers); return true; }
            if (event.key === Qt.Key_PageUp) { list.moveTo(list.cursor - 8, event.modifiers); return true; }
            if (event.key === Qt.Key_PageDown) { list.moveTo(list.cursor + 8, event.modifiers); return true; }
            return list.key(event.key, event.modifiers);
        }

        // ---- Header
        Item {
            id: header
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.leftMargin: 20
            anchors.rightMargin: 14
            height: 56

            Row {
                anchors.verticalCenter: parent.verticalCenter
                spacing: 10
                Rectangle {
                    width: 32; height: 32; radius: 16
                    color: Theme.accentSoftOn(QsWindow.window?.screen?.name ?? "")
                    Text { anchors.centerIn: parent; text: win.saveMode ? "󰆋" : "󰉋"; color: Theme.accentOn(QsWindow.window?.screen?.name ?? ""); font.family: Theme.iconFont; font.pixelSize: 17 }
                }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: win.titleText
                    color: Theme.fg
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSize + 4
                    font.weight: Font.DemiBold
                    elide: Text.ElideRight
                    width: Math.min(implicitWidth, card.width - 200)
                }
            }
            MouseArea {
                id: closeBtn
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                width: 34; height: 34
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: win.cancel()
                Rectangle { anchors.fill: parent; radius: 17; color: closeBtn.containsMouse ? Theme.surfaceHi : "transparent" }
                Text { anchors.centerIn: parent; text: "󰅖"; color: Theme.fg; font.family: Theme.iconFont; font.pixelSize: 17 }
            }
        }

        // ---- Sidebar + main files
        Item {
            id: body
            anchors.top: header.bottom
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: footer.top
            anchors.leftMargin: 18
            anchors.rightMargin: 18
            anchors.bottomMargin: 10

            Rectangle {
                id: sidebar
                anchors.left: parent.left
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                width: 186
                radius: Theme.radius
                color: Theme.surface
                border.width: 1
                border.color: Theme.border

                Flickable {
                    anchors.fill: parent
                    anchors.margins: 6
                    contentHeight: sideCol.implicitHeight
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds
                    Column {
                        id: sideCol
                        width: parent.width
                        spacing: 2
                        Repeater {
                            model: win.places
                            delegate: Rectangle {
                                required property var modelData
                                readonly property bool current: win.uri === modelData.uri
                                width: parent.width
                                height: 34
                                radius: 8
                                color: current ? Theme.accentSoftOn(QsWindow.window?.screen?.name ?? "") : (sideMouse.containsMouse ? Theme.surfaceHi : "transparent")
                                MouseArea {
                                    id: sideMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: win.go(modelData.uri)
                                }
                                Row {
                                    anchors.left: parent.left
                                    anchors.leftMargin: 10
                                    anchors.verticalCenter: parent.verticalCenter
                                    spacing: 8
                                    Text {
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: ({ home: "󰋜", desktop: "󰍹", documents: "󰈙", download: "󰇚", music: "󰝚", pictures: "󰋩", videos: "󰕧", root: "󰋊" })[modelData.id] ?? "󰉋"
                                        color: current ? Theme.accentOn(QsWindow.window?.screen?.name ?? "") : Theme.fgDim
                                        font.family: Theme.iconFont
                                        font.pixelSize: 15
                                    }
                                    Text {
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: I18n.t(modelData.label)
                                        color: Theme.fg
                                        font.family: Theme.font
                                        font.pixelSize: Theme.fontSize - 1
                                        elide: Text.ElideRight
                                        width: 130
                                    }
                                }
                            }
                        }
                    }
                }
            }

            // Main panel: path, list, status
            Rectangle {
                id: main
                anchors.left: sidebar.right
                anchors.leftMargin: 10
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                radius: Theme.radius
                color: Theme.surface
                border.width: 1
                border.color: Theme.border

                Row {
                    id: pathRow
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.margins: 8
                    anchors.leftMargin: 10
                    spacing: 8
                    height: 34
                    MouseArea {
                        width: 32; height: 32
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        enabled: win.parentUri !== "" && win.parentUri !== win.uri
                        opacity: enabled ? 1 : 0.35
                        onClicked: win.goUp()
                        Rectangle { anchors.fill: parent; radius: 8; color: parent.containsMouse ? Theme.surfaceHi : "transparent" }
                        Text { anchors.centerIn: parent; text: I18n.rtl ? "󰁞" : "󰁍"; color: Theme.fg; font.family: Theme.iconFont; font.pixelSize: 16 }
                    }
                    Text {
                        id: pathText
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width - 32 - 44 - 36 - 24
                        elide: Text.ElideMiddle
                        text: win.plain(win.uri)
                        color: Theme.fgDim
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSize - 1
                    }
                    MouseArea {
                        width: 34; height: 32
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: { win.newFolderName = I18n.t("FOLDER_NEW"); win.newFolderOpen = true; newFolderField.input.forceActiveFocus(); }
                        Rectangle { anchors.fill: parent; radius: 8; color: parent.containsMouse ? Theme.surfaceHi : "transparent" }
                        Text { anchors.centerIn: parent; text: "󰉋"; color: Theme.fg; font.family: Theme.iconFont; font.pixelSize: 16 }
                    }
                }
                CcField {
                    id: newFolderField
                    visible: win.newFolderOpen
                    anchors.top: pathRow.bottom
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.leftMargin: 12
                    anchors.rightMargin: 12
                    anchors.topMargin: 4
                    height: visible ? 34 : 0
                    placeholder: I18n.t("FOLDER_NEW")
                    text: win.newFolderName
                    onAccepted: text => { win.newFolderName = text; win.createFolder(); }
                    Keys.onEscapePressed: win.newFolderOpen = false
                    onTextChanged: win.newFolderName = text
                }

                SelectableList {
                    id: list
                    anchors.top: win.newFolderOpen ? newFolderField.bottom : pathRow.bottom
                    anchors.bottom: parent.bottom
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.topMargin: 6
                    anchors.margins: 8
                    items: win.entries
                    selected: win.selected
                    toggles: win.multiple && !win.saveMode && !win.directoryMode
                    selectable: e => !e.isDir && !win.directoryMode
                    rowHeight: Theme.touch ? 54 : 42
                    touch: Theme.touch
                    selectedColor: Theme.accentSoftOn(QsWindow.window?.screen?.name ?? "")
                    hoverColor: Theme.surfaceHi
                    lineColor: Theme.accentLineOn(QsWindow.window?.screen?.name ?? "")
                    onTouched: if (win.saveMode) nameField.input.forceActiveFocus(); else pathCard.forceActiveFocus()
                    onOpened: e => win.openRow(e)
                    onSelectedChanged: {
                        if (win.saveMode && selected.length === 1) {
                            const e = win.entries.find(x => x.uri === selected[0]);
                            if (e && !e.isDir) { win.filename = e.name; nameField.text = e.name; }
                        }
                    }
                    row: Item {
                        Item {
                            id: look
                            anchors.left: parent.left
                            anchors.leftMargin: 8
                            anchors.verticalCenter: parent.verticalCenter
                            width: 34; height: 34
                            Text {
                                anchors.centerIn: parent
                                visible: thumb.status !== Image.Ready
                                text: FileInfo.iconFor(modelData)
                                color: FileInfo.colorFor(modelData)
                                font.family: Theme.iconFont
                                font.pixelSize: 19
                            }
                            Image {
                                id: thumb
                                anchors.fill: parent
                                asynchronous: true
                                fillMode: Image.PreserveAspectCrop
                                sourceSize.width: 68
                                source: !modelData.isDir && modelData.mime.startsWith("image/") && modelData.size < 40e6 ? modelData.uri : ""
                            }
                        }
                        Column {
                            anchors.left: look.right
                            anchors.right: mark.left
                            anchors.leftMargin: 10
                            anchors.rightMargin: 10
                            anchors.verticalCenter: parent.verticalCenter
                            Text {
                                width: parent.width
                                elide: Text.ElideMiddle
                                text: modelData.displayName
                                color: Theme.fg
                                font.family: Theme.font
                                font.pixelSize: Theme.fontSize - 1
                            }
                            Text {
                                visible: !modelData.isDir
                                width: parent.width
                                elide: Text.ElideRight
                                text: FileInfo.humanSize(modelData.size) + "  ·  " + FileInfo.formatDate(modelData.mtime)
                                color: Theme.fgDim
                                font.family: Theme.font
                                font.pixelSize: Theme.fontSize - 3
                            }
                        }
                        Text {
                            id: mark
                            anchors.right: parent.right
                            anchors.rightMargin: 12
                            anchors.verticalCenter: parent.verticalCenter
                            width: 20
                            text: modelData.isDir ? (I18n.rtl ? "󰅁" : "󰅂") : (chosen ? "󰗠" : "")
                            color: chosen ? Theme.accentOn(QsWindow.window?.screen?.name ?? "") : Theme.fgDim
                            font.family: Theme.iconFont
                            font.pixelSize: 17
                        }
                    }
                }
                Text {
                    anchors.centerIn: list
                    width: list.width - 40
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.WordWrap
                    visible: win.problem !== "" || (!listCmd.busy && win.entries.length === 0)
                    text: win.problem !== "" ? win.problem : I18n.t("FOLDER_EMPTY")
                    color: win.problem !== "" ? Theme.bad : Theme.fgDim
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSize
                }
            }
        }

        // ---- Footer: filename + buttons
        Item {
            id: footer
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.margins: 16
            height: 42
            CcField {
                id: nameField
                visible: win.saveMode || (!win.directoryMode && win.filename !== "")
                anchors.left: parent.left
                width: Math.min(360, parent.width * 0.45)
                height: 36
                placeholder: I18n.t("FILE_NAME")
                onAccepted: text => { win.filename = text; win.finish(); }
            }
            Connections {
                target: nameField.input
                function onTextChanged() { if (win.saveMode) win.filename = nameField.text; }
            }
            Row {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                spacing: 8
                CcButton { text: I18n.t("CANCEL"); onClicked: win.cancel() }
                CcButton {
                    primary: true
                    enabled: win.saveMode ? win.filename.trim() !== "" : (win.directoryMode ? true : win.selected.length > 0 || win.filename !== "")
                    text: win.acceptText
                    onClicked: win.finish()
                }
            }
        }

        // ---- Confirmation (overwrite / new folder errors)
        Rectangle {
            visible: win.confirmReq !== null
            anchors.fill: parent
            radius: Theme.radius
            color: Qt.rgba(0, 0, 0, 0.55)
            MouseArea { anchors.fill: parent }
            Rectangle {
                anchors.centerIn: parent
                width: Math.min(parent.width - 80, 420)
                height: confirmCol.implicitHeight + 34
                radius: Theme.radius
                color: Theme.surface
                border.width: 1
                border.color: Theme.border
                Column {
                    id: confirmCol
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.margins: 18
                    spacing: 12
                    Text { text: win.confirmReq ? win.confirmReq.title : ""; color: Theme.fg; font.family: Theme.font; font.pixelSize: Theme.fontSize + 2; font.weight: Font.DemiBold }
                    Text { width: parent.width; wrapMode: Text.WordWrap; text: win.confirmReq ? win.confirmReq.text : ""; color: Theme.fgDim; font.family: Theme.font; font.pixelSize: Theme.fontSize - 1 }
                    Row {
                        anchors.right: parent.right
                        spacing: 8
                        CcButton { text: I18n.t("CANCEL"); onClicked: win.confirmReq = null }
                        CcButton {
                            primary: true
                            text: win.confirmReq ? win.confirmReq.button : I18n.t("SAVE")
                            onClicked: { const a = win.confirmReq ? win.confirmReq.action : null; win.confirmReq = null; if (a) a(); }
                        }
                    }
                }
            }
        }
    }
}
