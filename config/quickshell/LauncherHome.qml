import QtQuick
import Quickshell
import Quickshell.Widgets

// The launcher before anything is typed: the applications used most in large, then all of them.
// Categories can filter the apps (on the left or on top), shown either as tiles or as a list.
Item {
    id: root
    property var usual: []
    property var apps: []
    property var running: ({})
    property int index: 0
    property bool showCategories: false
    property string categoryPos: "left"      // left | top
    property string viewMode: "icons"        // icons | list
    property string category: "all"
    signal launch(var entry)
    signal ask(var entry)

    readonly property var catDefs: showCategories ? AppCategories.available(apps) : []
    readonly property bool catsOn: showCategories && catDefs.length > 0
    readonly property var cats: {
        const out = [{ id: "all", label: AppCategories.labelOf("all"), icon: AppCategories.iconOf("all") }];
        for (const d of catDefs) out.push({ id: d.id, label: AppCategories.labelOf(d.id), icon: d.icon });
        return out;
    }
    readonly property string currentCat: {
        const c = catsOn ? category : "all";
        return cats.some(x => x.id === c) ? c : "all";
    }
    readonly property var shownApps: AppCategories.appsIn(apps, currentCat)
    readonly property bool showUsual: currentCat === "all"
    readonly property int usualN: showUsual ? usual.length : 0
    readonly property int count: usualN + shownApps.length
    readonly property real sidebarW: catsOn && categoryPos === "left"
        ? Math.min(Theme.touch ? 196 : 166, Math.max(124, width * 0.38)) : 0
    readonly property real topCatsH: catsOn && categoryPos === "top" ? topFlow.height + 8 : 0
    readonly property real areaW: Math.max(1, width - (catsOn && categoryPos === "left" ? sidebarW + 10 : 0))
    readonly property int columns: Math.max(viewMode === "list" ? 1 : 2,
        Math.floor(areaW / (Theme.touch ? 128 : 112)))
    readonly property real rowH: Theme.touch ? 52 : 44
    readonly property real wanted: Math.max(mainH, sideH) + topCatsH

    readonly property real mainH: viewMode === "list" ? listColumn.height : iconColumn.height
    readonly property real sideH: catsOn && categoryPos === "left" ? sideColumn.height : 0
    readonly property var listEntries: {
        const out = [];
        if (root.usualN > 0) {
            out.push({ kind: "head", text: I18n.t("LAUNCH_MOST_USED") });
            for (let i = 0; i < root.usualN; i++) out.push({ kind: "app", entry: root.usual[i], place: i });
            if (root.shownApps.length > 0) out.push({ kind: "head", text: I18n.t("LAUNCH_ALL") });
        }
        for (let i = 0; i < root.shownApps.length; i++)
            out.push({ kind: "app", entry: root.shownApps[i], place: root.usualN + i });
        return out;
    }

    function entryAt(i: int): var { return i < usualN ? usual[i] : shownApps[i - usualN]; }
    function pickCategory(id: string): void {
        if (root.currentCat === id) return;
        root.category = id;
        root.index = 0;
        iconFlick.contentY = 0;
        listFlick.contentY = 0;
    }
    // Arrows: from one row to the next, the large ones being the first row
    function move(key: int): void {
        const t = usualN, n = shownApps.length;
        if (count === 0) return;
        let i = index;
        if (viewMode === "list") {
            if (key === Qt.Key_Right || key === Qt.Key_Down || key === Qt.Key_Tab) i++;
            else if (key === Qt.Key_Left || key === Qt.Key_Up || key === Qt.Key_Backtab) i--;
        } else if (key === Qt.Key_Right) i++;
        else if (key === Qt.Key_Left) i--;
        else if (key === Qt.Key_Down) i = i < t ? t + Math.min(i, n - 1) : i + columns < count ? i + columns
            : Math.floor((i - t) / columns) < Math.floor((n - 1) / columns) ? count - 1 : i;
        else if (key === Qt.Key_Up) i = i < t ? i : i - t < columns ? (t > 0 ? Math.min(i - t, t - 1) : i) : i - columns;
        index = Math.max(0, Math.min(count - 1, i));
        show();
    }
    function show(): void {
        if (count === 0) return;
        if (viewMode === "list") {
            const row = listEntries.findIndex(r => r.kind === "app" && r.place === index);
            const item = row >= 0 ? listRepeater.itemAt(row) : null;
            if (!item) return;
            const y = item.mapToItem(listColumn, 0, 0).y;
            if (y < listFlick.contentY + 8) listFlick.contentY = Math.max(0, y - 8);
            else if (y + item.height > listFlick.contentY + listFlick.height) listFlick.contentY = y + item.height - listFlick.height;
            return;
        }
        if (index < usualN) { iconFlick.contentY = 0; return; }
        const c = cells.itemAt(index - usualN);
        if (!c) return;
        const y = c.mapToItem(iconColumn, 0, 0).y;
        if (y < iconFlick.contentY + 8) iconFlick.contentY = Math.max(0, y - 8);
        else if (y + c.height > iconFlick.contentY + iconFlick.height) iconFlick.contentY = y + c.height - iconFlick.height;
    }
    function reset(): void {
        index = 0;
        category = "all";
        iconFlick.contentY = 0;
        listFlick.contentY = 0;
    }

    component Head: Text {
        color: Theme.fgDim
        font.family: Theme.font
        font.pixelSize: Theme.fontSize - 2
        font.weight: Font.DemiBold
        leftPadding: 8
    }

    component Tile: MouseArea {
        id: tile
        required property var modelData
        property int place: 0
        property bool large: false
        readonly property bool current: root.index === place
        width: root.areaW / root.columns
        height: large ? 112 : 96
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        cursorShape: Qt.PointingHandCursor
        // Only a pointer that moves chooses, not one the tiles slide under
        onPositionChanged: root.index = place
        onClicked: mouse => { root.index = place; if (mouse.button === Qt.RightButton) root.ask(modelData); else root.launch(modelData); }
        onPressAndHold: mouse => { if (mouse.button === Qt.LeftButton) root.ask(modelData); }

        Rectangle {
            anchors.fill: parent
            anchors.margins: 3
            radius: Theme.radius
            color: Theme.accentSoftOn(QsWindow.window?.screen?.name ?? "")
            border.width: 1
            border.color: Theme.accentLineOn(QsWindow.window?.screen?.name ?? "")
            opacity: tile.current ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: Animations.fast } }
        }
        Column {
            anchors.centerIn: parent
            width: parent.width - 14
            spacing: 7
            IconImage {
                anchors.horizontalCenter: parent.horizontalCenter
                implicitSize: tile.large ? 54 : 40
                asynchronous: true
                source: Quickshell.iconPath(tile.modelData.icon, "application-x-executable")
                scale: tile.pressed ? 0.92 : tile.current ? 1.1 : 1
                Behavior on scale {
                    enabled: Animations.animOn
                    SpringAnimation { spring: 5 * Animations.sk; damping: Math.min(1, 0.28 * Animations.dk) }
                }
            }
            Text {
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                elide: Text.ElideRight
                text: tile.modelData.name
                color: Theme.fg
                font.family: Theme.font
                font.pixelSize: Theme.fontSize - (tile.large ? 1 : 2)
                font.weight: tile.current ? Font.DemiBold : Font.Normal
            }
        }
        // It has a window open
        Rectangle {
            visible: root.running[tile.modelData.id] === true
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 6
            width: 14; height: 3; radius: 1.5
            color: Theme.accentOn(QsWindow.window?.screen?.name ?? "")
        }
    }

    component ListRow: MouseArea {
        id: row
        property var entry: null
        property int place: 0
        readonly property bool current: root.index === place
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        cursorShape: Qt.PointingHandCursor
        onPositionChanged: root.index = place
        onClicked: mouse => { root.index = place; if (mouse.button === Qt.RightButton) root.ask(entry); else root.launch(entry); }
        onPressAndHold: mouse => { if (mouse.button === Qt.LeftButton) root.ask(entry); }

        Rectangle {
            anchors.fill: parent
            radius: Theme.radius - 4
            color: Theme.accentSoftOn(QsWindow.window?.screen?.name ?? "")
            border.width: 1
            border.color: Theme.accentLineOn(QsWindow.window?.screen?.name ?? "")
            opacity: row.current ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: Animations.fast } }
        }
        IconImage {
            id: rowIcon
            anchors.left: parent.left
            anchors.leftMargin: 10
            anchors.verticalCenter: parent.verticalCenter
            implicitSize: Theme.touch ? 32 : 28
            asynchronous: true
            source: Quickshell.iconPath(row.entry?.icon ?? "", "application-x-executable")
            scale: row.current ? 1.08 : 1
            Behavior on scale {
                enabled: Animations.animOn
                SpringAnimation { spring: 5 * Animations.sk; damping: Math.min(1, 0.28 * Animations.dk) }
            }
        }
        Column {
            anchors.left: rowIcon.right
            anchors.leftMargin: 12
            anchors.right: parent.right
            anchors.rightMargin: 14
            anchors.verticalCenter: parent.verticalCenter
            spacing: 1
            Text {
                width: parent.width
                elide: Text.ElideRight
                text: row.entry?.name ?? ""
                color: Theme.fg
                font.family: Theme.font
                font.pixelSize: Theme.fontSize
                font.weight: row.current ? Font.DemiBold : Font.Normal
            }
            Text {
                readonly property string sub: row.entry?.comment || row.entry?.genericName || ""
                width: parent.width
                visible: sub !== ""
                elide: Text.ElideRight
                text: sub
                color: Theme.fgDim
                font.family: Theme.font
                font.pixelSize: Theme.fontSize - 2
            }
        }
        Rectangle {
            visible: row.entry ? root.running[row.entry.id] === true : false
            anchors.right: parent.right
            anchors.rightMargin: 14
            anchors.verticalCenter: parent.verticalCenter
            width: 7; height: 7; radius: 3.5
            color: Theme.accentOn(QsWindow.window?.screen?.name ?? "")
        }
    }

    // ---- Categories: on the left, as a sidebar
    Flickable {
        id: sideFlick
        visible: root.catsOn && root.categoryPos === "left"
        x: 0; y: 0
        width: root.sidebarW
        height: parent.height
        clip: true
        contentHeight: sideColumn.height
        boundsBehavior: Flickable.StopAtBounds
        Column {
            id: sideColumn
            width: parent.width
            spacing: 2
            Repeater {
                model: root.cats
                delegate: MouseArea {
                    id: catItem
                    required property var modelData
                    readonly property bool current: root.currentCat === modelData.id
                    width: sideColumn.width
                    height: Theme.touch ? 42 : 34
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.pickCategory(modelData.id)
                    Rectangle {
                        anchors.fill: parent
                        anchors.margins: 1
                        radius: Theme.radius - 4
                        color: catItem.current ? Theme.accentSoftOn(QsWindow.window?.screen?.name ?? "")
                            : catItem.containsMouse ? Theme.surfaceHi : "transparent"
                        border.width: 1
                        border.color: catItem.current ? Theme.accentLineOn(QsWindow.window?.screen?.name ?? "") : "transparent"
                        Behavior on color { ColorAnimation { duration: Animations.fast } }
                    }
                    Text {
                        id: catIcon
                        anchors.left: parent.left
                        anchors.leftMargin: 9
                        anchors.verticalCenter: parent.verticalCenter
                        text: catItem.modelData.icon
                        color: catItem.current ? Theme.accentOn(QsWindow.window?.screen?.name ?? "") : Theme.fgDim
                        font.family: Theme.iconFont
                        font.pixelSize: 14
                    }
                    Text {
                        anchors.left: catIcon.right
                        anchors.leftMargin: 9
                        anchors.right: parent.right
                        anchors.rightMargin: 8
                        anchors.verticalCenter: parent.verticalCenter
                        elide: Text.ElideRight
                        text: catItem.modelData.label
                        color: catItem.current ? Theme.fg : Theme.fgDim
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSize - 1
                        font.weight: catItem.current ? Font.DemiBold : Font.Normal
                    }
                }
            }
        }
    }

    // ---- Categories: on top, as chips
    Flow {
        id: topFlow
        visible: root.catsOn && root.categoryPos === "top"
        x: 0; y: 0
        width: root.width
        spacing: 6
        Repeater {
            model: root.cats
            delegate: Rectangle {
                id: chip
                required property var modelData
                readonly property bool current: root.currentCat === modelData.id
                width: chipRow.implicitWidth + 20
                height: Theme.touch ? 38 : 32
                radius: height / 2
                color: current ? Theme.accentSoftOn(QsWindow.window?.screen?.name ?? "")
                    : chipArea.containsMouse ? Theme.surfaceHi : Theme.surface
                border.width: 1
                border.color: current ? Theme.accentLineOn(QsWindow.window?.screen?.name ?? "") : Theme.border
                Behavior on color { ColorAnimation { duration: Animations.fast } }
                Row {
                    id: chipRow
                    anchors.centerIn: parent
                    spacing: 6
                    Text {
                        text: chip.modelData.icon
                        color: chip.current ? Theme.accentOn(QsWindow.window?.screen?.name ?? "") : Theme.fgDim
                        font.family: Theme.iconFont
                        font.pixelSize: 13
                    }
                    Text {
                        text: chip.modelData.label
                        color: chip.current ? Theme.fg : Theme.fgDim
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSize - 2
                        font.weight: chip.current ? Font.DemiBold : Font.Normal
                    }
                }
                MouseArea {
                    id: chipArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.pickCategory(chip.modelData.id)
                }
            }
        }
    }

    Item {
        id: area
        x: root.catsOn && root.categoryPos === "left" ? root.sidebarW + 10 : 0
        y: root.catsOn && root.categoryPos === "top" ? root.topCatsH : 0
        width: parent.width - x
        height: parent.height - y

        Flickable {
            id: iconFlick
            anchors.fill: parent
            visible: root.viewMode !== "list"
            clip: true
            contentHeight: iconColumn.height
            boundsBehavior: Flickable.StopAtBounds
            Behavior on contentY { enabled: !iconFlick.moving; NumberAnimation { duration: Animations.med; easing.type: Easing.OutCubic } }

            Column {
                id: iconColumn
                width: parent.width
                spacing: 6
                Head { visible: root.usualN > 0; text: I18n.t("LAUNCH_MOST_USED") }
                Row {
                    visible: root.usualN > 0
                    Repeater {
                        model: root.usualN > 0 ? root.usual : []
                        Tile { required property int index; place: index; large: true }
                    }
                }
                Head {
                    visible: root.shownApps.length > 0
                    topPadding: root.usualN > 0 ? 6 : 0
                    text: root.currentCat === "all" ? I18n.t("LAUNCH_ALL") : AppCategories.labelOf(root.currentCat)
                }
                Grid {
                    id: cells
                    visible: root.shownApps.length > 0
                    columns: root.columns
                    Repeater {
                        model: root.shownApps
                        Tile { required property int index; place: root.usualN + index }
                    }
                }
            }
        }

        Flickable {
            id: listFlick
            anchors.fill: parent
            visible: root.viewMode === "list"
            clip: true
            contentHeight: listColumn.height
            boundsBehavior: Flickable.StopAtBounds
            Behavior on contentY { enabled: !listFlick.moving; NumberAnimation { duration: Animations.med; easing.type: Easing.OutCubic } }

            Column {
                id: listColumn
                width: parent.width
                spacing: 2
                Repeater {
                    id: listRepeater
                    model: root.listEntries
                    delegate: Item {
                        id: lrow
                        required property var modelData
                        property int place: modelData.place ?? -1
                        width: listColumn.width
                        height: modelData.kind === "head" ? 28 : root.rowH
                        Text {
                            visible: lrow.modelData.kind === "head"
                            width: parent.width
                            height: parent.height
                            verticalAlignment: Text.AlignVCenter
                            leftPadding: 8
                            elide: Text.ElideRight
                            text: lrow.modelData.kind === "head" ? lrow.modelData.text : ""
                            color: Theme.fgDim
                            font.family: Theme.font
                            font.pixelSize: Theme.fontSize - 2
                            font.weight: Font.DemiBold
                        }
                        ListRow {
                            visible: lrow.modelData.kind === "app"
                            anchors.fill: parent
                            entry: lrow.modelData.entry
                            place: lrow.place
                        }
                    }
                }
            }
        }
    }
}
