import QtQuick
import QtQuick.Controls

// Grid of files with the same selection gestures as SelectableList:
//   click: this one alone; Ctrl + click: add or remove; Shift + click: up to here;
//   drag from a file: carry the selected files; drag from an empty spot: select a block;
//   arrows, Page and Home/End move, with Shift they extend, with Ctrl they only move.
// Items need a `uri`. `cell` is a component getting `modelData` and `chosen` from its Loader.
Item {
    id: root

    property var items: []
    property var selected: []          // uris; may hold some that are not in `items`
    property int cursor: -1
    property var store: null           // optional shared QtObject { selected, cursor } for several views
    readonly property var currentSelected: store ? store.selected : selected
    readonly property int currentCursor: store ? store.cursor : cursor
    property bool toggles: false
    property var selectable: () => true
    property bool touch: false
    property bool mirrored: false
    property real cellWidth: 108
    property real cellHeight: 82
    property real spacing: 6
    property color selectedColor: "#335588ff"
    property color hoverColor: "#22ffffff"
    property color lineColor: "#5588ff"
    property bool showCursor: true
    property Component cell

    property bool carries: false
    property var dropOn: null
    signal dropped(var uris, var item, real x, real y)
    signal touched()
    signal opened(var item)
    signal menuAsked(var item, real x, real y)

    property int anchor: -1
    property var base: []
    readonly property var chosen: new Set(currentSelected)
    readonly property int columns: Math.max(1, Math.floor((list.width + spacing) / (cellWidth + spacing)))

    function setSelected(v): void { if (store) store.selected = v; else selected = v; }
    function setCursor(v): void { if (store) store.cursor = v; else cursor = v; }
    onItemsChanged: { anchor = -1; if (currentCursor >= items.length) setCursor(items.length - 1); }

    function range(a: int, b: int): var {
        return items.slice(Math.max(0, Math.min(a, b)), Math.max(a, b) + 1).filter(selectable).map(e => e.uri);
    }
    function union(a: var, b: var): var { return Array.from(new Set([...a, ...b])); }
    function setAnchor(i: int): void { anchor = i; base = currentSelected; }
    function only(i: int): void { setSelected([items[i].uri]); setCursor(i); setAnchor(i); }
    function toggle(i: int): void {
        if (!selectable(items[i])) return;
        const uri = items[i].uri, cur = currentSelected;
        setSelected(chosen.has(uri) ? cur.filter(u => u !== uri) : [...cur, uri]);
        setCursor(i);
        setAnchor(i);
    }
    function extend(i: int, keep: bool): void {
        if (anchor < 0) setAnchor(currentCursor >= 0 ? currentCursor : i);
        setSelected(keep ? union(base, range(anchor, i)) : range(anchor, i));
        setCursor(i);
    }
    function selectAll(): void {
        const cur = currentSelected;
        setSelected(union(toggles ? cur : [], items.filter(selectable).map(e => e.uri)));
    }
    function pick(i: int, mods: int): void {
        const ctrl = (mods & Qt.ControlModifier) !== 0;
        if (!selectable(items[i])) { setCursor(i); opened(items[i]); }
        else if (mods & Qt.ShiftModifier) extend(i, ctrl || toggles);
        else if (ctrl || toggles) toggle(i);
        else only(i);
    }
    function moveTo(target: int, mods: int): void {
        if (items.length === 0) return;
        const i = Math.max(0, Math.min(items.length - 1, target));
        if (mods & Qt.ShiftModifier) extend(i, toggles || (mods & Qt.ControlModifier) !== 0);
        else if (toggles || (mods & Qt.ControlModifier)) { setCursor(i); anchor = -1; }
        else only(i);
        list.positionViewAtIndex(i, GridView.Contain);
    }
    function key(k: int, mods: int): bool {
        const cols = Math.max(1, columns);
        const page = Math.max(1, Math.floor(list.height / (cellHeight + spacing)) - 1) * cols;
        if (k === Qt.Key_Right) moveTo(currentCursor + 1, mods);
        else if (k === Qt.Key_Left) moveTo(currentCursor - 1, mods);
        else if (k === Qt.Key_Down) moveTo(currentCursor + cols, mods);
        else if (k === Qt.Key_Up) moveTo(currentCursor - cols, mods);
        else if (k === Qt.Key_PageDown) moveTo(currentCursor + page, mods);
        else if (k === Qt.Key_PageUp) moveTo(currentCursor - page, mods);
        else if (k === Qt.Key_Home) moveTo(0, mods);
        else if (k === Qt.Key_End) moveTo(items.length - 1, mods);
        else return false;
        return true;
    }
    function pointOf(i: int): point {
        const cols = Math.max(1, columns);
        const col = i % cols, row = Math.floor(i / cols);
        return Qt.point(col * (cellWidth + spacing) - list.originX,
                        row * (cellHeight + spacing) + list.originY - list.contentY);
    }
    function at(x: real, y: real): int {
        if (items.length === 0) return -1;
        const cols = Math.max(1, columns);
        const stepX = cellWidth + spacing, stepY = cellHeight + spacing;
        const col = Math.floor(x / stepX);
        const row = Math.floor((y + list.contentY - list.originY) / stepY);
        if (col < 0 || col >= cols || row < 0) return -1;
        const i = row * cols + col;
        if (i < 0 || i >= items.length) return -1;
        if (x > col * stepX + cellWidth) return -1;
        return i;
    }

    GridView {
        id: list
        anchors.fill: parent
        clip: true
        model: root.items
        cellWidth: root.cellWidth + root.spacing
        cellHeight: root.cellHeight + root.spacing
        boundsBehavior: Flickable.StopAtBounds
        ScrollBar.vertical: ScrollBar { z: 1; policy: list.contentHeight > list.height ? ScrollBar.AsNeeded : ScrollBar.AlwaysOff }

        delegate: Item {
            id: cellItem
            required property var modelData
            required property int index
            readonly property bool chosen: root.chosen.has(modelData.uri)
            width: root.cellWidth
            height: root.cellHeight
            Rectangle {
                anchors.fill: parent
                radius: 10
                color: cellItem.chosen ? root.selectedColor : area.hovered === cellItem.index ? root.hoverColor : "transparent"
                border.width: root.showCursor && cellItem.index === root.currentCursor ? 1 : 0
                border.color: root.lineColor
            }
            Loader {
                anchors.fill: parent
                readonly property var modelData: cellItem.modelData
                readonly property bool chosen: cellItem.chosen
                sourceComponent: root.cell
            }
        }

        DropArea {
            id: landing
            parent: list
            anchors.fill: parent
            enabled: root.dropOn !== null
            keys: ["text/uri-list"]
            readonly property int row: {
                if (!containsDrag || root.dropOn === null) return -1;
                const i = root.at(drag.x, drag.y);
                return i >= 0 && root.dropOn(root.items[i]) ? i : -1;
            }
            onDropped: drop => {
                const i = row, uris = drop.urls.map(u => u.toString());
                if (uris.length === 0) return;
                drop.accept(Qt.CopyAction);
                root.dropped(uris, i >= 0 ? root.items[i] : null, drop.x, drop.y);
            }
            Rectangle {
                anchors.fill: parent
                visible: landing.containsDrag
                color: "transparent"
                radius: 6
                border.width: landing.row < 0 ? 2 : 0
                border.color: root.lineColor
                Rectangle {
                    visible: landing.row >= 0
                    property point spot: landing.row >= 0 ? root.pointOf(landing.row) : Qt.point(0, 0)
                    x: spot.x
                    y: spot.y
                    width: root.cellWidth
                    height: root.cellHeight
                    radius: 10
                    color: root.selectedColor
                    border.width: 2
                    border.color: root.lineColor
                }
            }
        }

        // What follows the pointer while files are carried
        Rectangle {
            id: carrier
            property bool waiting: false
            property string label: ""
            function take(e: var): void {
                const all = root.items.filter(i => root.chosen.has(i.uri)).map(i => i.uri);
                label = all.length > 1 ? all.length + " " + I18n.t("ITEMS_LOWER") : e.displayName || e.name || "";
                Drag.mimeData = { "text/uri-list": all.join("\r\n") + "\r\n" };
                waiting = true;
                const go = image => {
                    if (!waiting) return;
                    waiting = false;
                    if (!area.pressed) return;
                    if (image) Drag.imageSource = image.url;
                    Drag.active = true;
                };
                if (!carrier.grabToImage(go)) go(null);
            }
            parent: list
            x: -10000
            width: Math.min(260, carried.implicitWidth + 24)
            height: 32
            radius: 8
            color: "#22232e"
            border.width: 1
            border.color: root.lineColor
            Drag.dragType: Drag.Automatic
            Drag.supportedActions: Qt.CopyAction
            Drag.onDragFinished: Drag.active = false
            Text {
                id: carried
                anchors.centerIn: parent
                width: Math.min(implicitWidth, 236)
                text: carrier.label
                elide: Text.ElideMiddle
                color: "#eceffa"
                font.family: Theme.font
                font.pixelSize: Theme.fontSize - 1
            }
        }

        MouseArea {
            id: area
            parent: list
            anchors.fill: parent
            hoverEnabled: true
            preventStealing: !scrolls
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            cursorShape: hovered >= 0 && !band ? Qt.PointingHandCursor : Qt.ArrowCursor

            readonly property int hovered: containsMouse && !band ? root.at(mouseX, mouseY) : -1
            property bool finger: false
            readonly property bool scrolls: root.touch || finger
            property bool band: false
            property int held: -1
            property string last: ""
            property point start
            property var before: []

            function sweep(): void {
                const stepX = root.cellWidth + root.spacing, stepY = root.cellHeight + root.spacing;
                const y = Math.max(0, Math.min(height, mouseY)) + list.contentY;
                const top = Math.min(start.y, y) - list.originY, bottom = Math.max(start.y, y) - list.originY;
                const left = Math.min(start.x, mouseX), right = Math.max(start.x, mouseX);
                const cols = Math.max(1, root.columns);
                const c0 = Math.max(0, Math.floor(left / stepX));
                const c1 = Math.min(cols - 1, Math.floor(right / stepX));
                const r0 = Math.max(0, Math.floor(top / stepY));
                const r1 = Math.floor(bottom / stepY);
                const out = [];
                for (let r = r0; r <= r1; r++) {
                    for (let c = c0; c <= c1; c++) {
                        const i = r * cols + c;
                        if (i < root.items.length && root.selectable(root.items[i])) out.push(root.items[i].uri);
                    }
                }
                root.setSelected(out.length > 0 ? root.union(before, out) : before);
                if (out.length > 0) {
                    const i = y < start.y ? r0 * cols + c0 : r1 * cols + c1;
                    root.setCursor(Math.max(0, Math.min(root.items.length - 1, i)));
                }
            }

            onPressed: mouse => {
                root.touched();
                finger = mouse.source !== Qt.MouseEventNotSynthesized;
                band = false;
                const i = root.at(mouse.x, mouse.y);
                held = root.carries && !scrolls && i >= 0 && mouse.button === Qt.LeftButton && !mouse.modifiers ? i : -1;
                start = Qt.point(mouse.x, mouse.y + list.contentY);
            }
            onPositionChanged: mouse => {
                if (!pressed || scrolls || !(mouse.buttons & Qt.LeftButton)) return;
                if (!band) {
                    if (Math.hypot(mouse.x - start.x, mouse.y + list.contentY - start.y) < 8) return;
                    if (held >= 0) {
                        const e = root.items[held];
                        held = -1;
                        if (!e) return;
                        if (!root.chosen.has(e.uri)) root.only(root.items.indexOf(e));
                        carrier.take(e);
                        return;
                    }
                    if (carrier.Drag.active || carrier.waiting) return;
                    before = root.toggles || (mouse.modifiers & (Qt.ControlModifier | Qt.ShiftModifier)) ? root.currentSelected : [];
                    band = true;
                }
                sweep();
            }
            onReleased: if (band) { root.setAnchor(root.currentCursor); endBand.start(); }
            onCanceled: { band = false; held = -1; }
            Timer { id: endBand; interval: 0; onTriggered: area.band = false }

            onClicked: mouse => {
                if (band) return;
                const i = root.at(mouse.x, mouse.y);
                last = i < 0 ? "" : root.items[i].uri;
                if (mouse.button === Qt.RightButton) {
                    if (i < 0) return;
                    if (!root.chosen.has(root.items[i].uri)) root.only(i);
                    root.menuAsked(root.items[i], mouse.x, mouse.y);
                } else if (i < 0) {
                    if (!root.toggles && !mouse.modifiers) root.setSelected([]);
                } else {
                    root.pick(i, mouse.modifiers);
                }
            }
            onDoubleClicked: mouse => {
                const i = root.at(mouse.x, mouse.y);
                if (i >= 0 && root.items[i].uri === last && mouse.button === Qt.LeftButton && !(mouse.modifiers & (Qt.ControlModifier | Qt.ShiftModifier))) root.opened(root.items[i]);
            }

            Timer {
                interval: 30
                repeat: true
                running: area.band && (area.mouseY < 0 || area.mouseY > area.height)
                onTriggered: {
                    const by = area.mouseY < 0 ? Math.max(-24, area.mouseY / 3) : Math.min(24, (area.mouseY - area.height) / 3);
                    list.contentY = Math.max(list.originY, Math.min(list.originY + Math.max(0, list.contentHeight - list.height), list.contentY + by));
                    area.sweep();
                }
            }
            Rectangle {
                visible: area.band
                x: Math.min(area.start.x, area.mouseX)
                y: Math.min(area.start.y - list.contentY + list.originY, area.mouseY)
                width: Math.abs(area.mouseX - area.start.x)
                height: Math.abs(area.mouseY - area.start.y + list.contentY)
                radius: 4
                color: root.hoverColor
                border.width: 1
                border.color: root.lineColor
            }
        }
    }
}
