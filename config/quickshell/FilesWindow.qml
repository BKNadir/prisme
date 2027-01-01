import QtQuick
import QtQuick.Controls.Basic
import Quickshell
import Quickshell.Io

// Gestionnaire de fichiers Quickshell : onglets, double panneau côte à côte,
// opérations courantes, corbeille, et partages réseau (SMB, NFS, SFTP, FTP, WebDAV, DAVS)
// via le backend GIO ~/.local/bin/qs-files. Fenêtre gérée par Hyprland (déplaçable,
// redimensionnable, épinglable comme toute fenêtre).
// One of the windows of FileManager.qml.
FloatingWindow {
    id: win

    property bool open: false
    title: I18n.t("FILES")
    implicitWidth: 1320
    implicitHeight: 860
    color: "transparent"
    readonly property string helper: Quickshell.env("HOME") + "/.local/bin/qs-files"
    readonly property string archiver: Quickshell.env("HOME") + "/.local/bin/qs-archive"
    readonly property string homeUri: Quickshell.env("HOME") !== "" ? "file://" + Quickshell.env("HOME") : "file:///"

    // onglets : [{ title, left: snapshot, right: snapshot|null, split: bool, active: "left"|"right" }]
    property var tabs: []
    property int tabIndex: -1
    readonly property bool isSplit: tabIndex >= 0 && tabIndex < tabs.length ? !!tabs[tabIndex].split : false
    readonly property var activePane: paneB.active ? paneB : paneA
    readonly property var otherPane: paneB.active ? paneA : paneB

    property var places: []
    property var mounts: []
    property bool busy: false
    property string opLabel: ""
    property string opKind: ""
    property real opDone: 0
    property real opTotal: 0
    property string opUnit: "bytes"
    property bool opHasProgress: false
    property bool opCancelling: false
    property string opInput: ""
    property var opResult: null
    property var opAfter: null
    property string toast: ""
    property bool toastBad: false

    property var dialog: null         // { mode: mkdir|touch|rename|compress|unlock, title, value, parentUri, target }
    property var confirmReq: null     // { title, text, button, action }
    property var contextMenu: null    // { pane, entry, x, y }
    property bool shareOpen: false
    property bool shareBusy: false
    property string shareError: ""
    property bool columnsOpen: false
    property real columnsX: 0
    property real columnsY: 0
    property bool viewMenuOpen: false
    property real viewMenuX: 0
    property real viewMenuY: 0
    property var shareForm: ({ scheme: "smb", host: "", path: "", user: "", password: "", domain: "", anonymous: false })

    // Fields of the detailed list, in the order they are shown.
    readonly property var fileColumnDefs: [
        { key: "extension", label: "COL_EXTENSION", width: 88, right: false },
        { key: "size", label: "SIZE", width: 76, right: true },
        { key: "type", label: "TYPE", width: 108, right: false },
        { key: "mime", label: "COL_MIME", width: 150, right: false },
        { key: "permissions", label: "COL_PERMISSIONS", width: 108, right: false },
        { key: "mode", label: "COL_MODE", width: 64, right: false },
        { key: "owner", label: "COL_OWNER", width: 106, right: false },
        { key: "group", label: "COL_GROUP", width: 106, right: false },
        { key: "uid", label: "COL_UID", width: 72, right: true },
        { key: "gid", label: "COL_GID", width: 72, right: true },
        { key: "links", label: "COL_LINKS", width: 64, right: true },
        { key: "modified", label: "MODIFIED", width: 128, right: true },
        { key: "created", label: "COL_CREATED", width: 128, right: true },
        { key: "accessed", label: "COL_ACCESSED", width: 128, right: true },
        { key: "changed", label: "COL_CHANGED", width: 128, right: true },
        { key: "target", label: "COL_TARGET", width: 176, right: false },
        { key: "inode", label: "COL_INODE", width: 100, right: true }
    ]
    function setView(key: string): void {
        if (!["details", "small", "large"].includes(key)) return;
        Settings.data.filesView = key;
        win.viewMenuOpen = false;
        win.columnsOpen = false;
    }

    // ---- Fenêtre ------------------------------------------------------------
    visible: open || card.opacity > 0.01

    function close(): void {
        win.dialog = null;
        win.confirmReq = null;
        win.contextMenu = null;
        win.shareOpen = false;
        win.shareBusy = false;
        win.shareError = "";
        win.columnsOpen = false;
        win.viewMenuOpen = false;
        win.open = false;
    }
    function openPath(path: string): void {
        if (!win.open) { ShellState.closeAll(); win.open = true; }
        if (win.tabs.length === 0) win.newTab(path);
        else win.activePane.navigate(path, true);
    }

    onClosed: if (win.open) {
        win.dialog = null; win.confirmReq = null; win.contextMenu = null; win.shareOpen = false; win.shareBusy = false; win.shareError = ""; win.columnsOpen = false; win.viewMenuOpen = false;
        win.open = false;
    }
    onOpenChanged: {
        if (open) {
            placesCmd.run([helper, "places"]);
            if (tabs.length === 0) newTab(homeUri);
            focusTimer.restart();
        } else {
            dialog = null; confirmReq = null; contextMenu = null; shareOpen = false; shareBusy = false; shareError = ""; columnsOpen = false; viewMenuOpen = false;
            if (paneA.uri !== "") snapshotTab();
        }
    }
    Timer { id: focusTimer; interval: 70; onTriggered: card.forceActiveFocus() }

    // ---- Utilitaires --------------------------------------------------------
    function formatLocation(uri: string): string {
        if (!uri) return "";
        if (uri.startsWith("file://")) {
            let path = uri.slice(7);
            try { path = decodeURIComponent(path) || "/"; } catch (e) {}
            // The phone's folder goes by the phone's name.
            return path.startsWith(phoneMounts) ? path.slice(phoneMounts.length) : path;
        }
        return uri;
    }
    // ---- The phone's storage: a folder the my-phone daemon mounts on demand
    readonly property string phoneMounts: Quickshell.env("XDG_RUNTIME_DIR") + "/my-phone/"
    readonly property var storage: Phone.topics.storage ?? ({})
    property bool phoneOpening: false
    // Something changed on the phone.
    readonly property int phoneVersion: storage.version ?? 0
    onPhoneVersionChanged: if (open) [paneA, paneB].forEach(pane => { if (onPhone(pane.uri) && !pane.loading) pane.refresh(); })
    function onPhone(uri: string): bool { return uri.startsWith("file://" + phoneMounts); }
    // Opens it in `pane`, at `uri` or at its root.
    function openPhone(pane: var, uri: string): void {
        if (phoneOpening || !pane) return;
        phoneOpening = true;
        Phone.run("storage.open", null, error => {
            phoneOpening = false;
            if (error || !storage.path) { showToast(error || I18n.t("ERR_FOLDER_OPEN"), true); return; }
            pane.navigate(uri || "file://" + encodeURI(storage.path), true);
        });
        if (Phone.error) { phoneOpening = false; showToast(Phone.error, true); }
    }
    // What is typed in the location bar: "OnePlus 13/DCIM" is on the phone.
    function typedLocation(text: string): string {
        const name = (storage.path ?? "").split("/").pop();
        return name && (text === name || text.startsWith(name + "/")) ? phoneMounts + text : text;
    }

    function locationLabel(uri: string): string {
        if (!uri) return "";
        if (uri === homeUri || uri === "file://" + Quickshell.env("HOME")) return I18n.t("HOME");
        if (uri === "trash:///") return I18n.t("TRASH");
        if (uri.startsWith("file://")) {
            const p = formatLocation(uri);
            if (p === "/") return I18n.t("SYSTEM");
            return p.replace(/\/+$/, "").split("/").pop() || "/";
        }
        return uri;
    }
    function focusRoot(): void { card.forceActiveFocus(); }
    function showToast(msg: string, bad: bool): void {
        toast = msg; toastBad = bad; toastTimer.restart();
    }
    Timer { id: toastTimer; interval: 2800; onTriggered: win.toast = "" }


    // ---- Onglets ------------------------------------------------------------
    function snapshotTab(): void {
        if (tabIndex < 0 || tabIndex >= tabs.length) return;
        const t = tabs[tabIndex];
        t.left = paneA.snapshot();
        if (t.split) t.right = paneB.snapshot();
        t.title = locationLabel(t.left.uri);
        tabs = tabs.slice();
    }
    function loadTab(i: int): void {
        const t = tabs[i];
        if (!t) return;
        tabIndex = i;
        paneA.restore(t.left);
        if (t.split) {
            paneB.restore(t.right ?? t.left);
            paneA.active = t.active !== "right";
            paneB.active = t.active === "right";
        } else {
            paneB.clear();
            paneA.active = true;
        }
    }
    function newTab(uri: string): void {
        if (tabIndex >= 0 && tabIndex < tabs.length) snapshotTab();
        const u = (uri && uri !== "") ? uri : homeUri;
        const snap = { uri: u, history: [], histIndex: -1, showHidden: false, filterText: "" };
        tabs = tabs.concat([{ title: locationLabel(u), left: snap, right: null, split: false, active: "left" }]);
        loadTab(tabs.length - 1);
        Qt.callLater(() => card.forceActiveFocus());
    }
    function switchTab(i: int): void {
        if (i === tabIndex || i < 0 || i >= tabs.length) return;
        snapshotTab();
        loadTab(i);
    }
    function closeTab(i: int): void {
        if (i < 0 || i >= tabs.length) return;
        if (tabs.length === 1) { win.close(); return; }
        if (i === tabIndex) snapshotTab();
        const old = tabIndex;
        const arr = tabs.slice();
        arr.splice(i, 1);
        tabs = arr;
        let next = old;
        if (old > i) next = old - 1;
        else if (old === i) next = Math.min(i, arr.length - 1);
        tabIndex = -1;
        loadTab(next);
    }
    function toggleSplit(): void {
        if (tabIndex < 0 || tabIndex >= tabs.length) return;
        snapshotTab();
        const t = tabs[tabIndex];
        t.split = !t.split;
        if (t.split) {
            const u = homeUri;
            t.right = { uri: u, history: [], histIndex: -1, showHidden: false, filterText: "" };
            t.active = "left";
            tabs = tabs.slice();
            paneB.restore(t.right);
            paneB.active = false;
            paneA.active = true;
        } else {
            t.right = null;
            t.active = "left";
            tabs = tabs.slice();
            paneB.clear();
            paneA.active = true;
            paneB.active = false;
        }
    }
    function setActivePane(which: string): void {
        if (which === "right" && !isSplit) return;
        paneA.active = which === "left";
        paneB.active = which === "right";
        if (tabIndex >= 0 && tabIndex < tabs.length) {
            const t = tabs[tabIndex];
            if (t.active !== which) { t.active = which; }
        }
    }
    function onPaneNavigated(pane): void {
        if (tabIndex < 0 || tabIndex >= tabs.length) return;
        const t = tabs[tabIndex];
        if (pane === paneA) { t.left = paneA.snapshot(); t.title = locationLabel(paneA.uri); }
        else if (pane === paneB) t.right = paneB.snapshot();
        tabs = tabs.slice();
    }

    // ---- Archives (bin/qs-archive)
    // An archive opened from elsewhere: its folder is shown, then what to do with it is asked.
    property string archiveToAsk: ""
    function openArchive(path: string): void {
        const uri = path.includes("://") ? path : "file://" + path.split("/").map(encodeURIComponent).join("/");
        openPath(uri.replace(/\/[^\/]*$/, "") || "/");
        archiveToAsk = uri;
    }
    function askAboutArchive(pane): void {
        if (archiveToAsk === "" || pane !== activePane) return;
        const plain = u => { try { return decodeURIComponent(u); } catch (e) { return u; } };
        const i = pane.shown.findIndex(x => plain(x.uri) === plain(archiveToAsk));
        archiveToAsk = "";
        if (i < 0) return;
        const e = pane.shown[i];
        pane.selectOnly(i);
        confirmReq = { title: I18n.t("ARCHIVE_EXTRACT_ASK"), text: e.displayName || e.name, button: I18n.t("EXTRACT_HERE"), safe: true, action: () => extract(e, "") };
    }
    function extract(entry, password: string): void {
        const pane = activePane;
        runOp([archiver, "extract", entry.uri], password + "\n", I18n.t("ARCHIVE_EXTRACTED"), res => {
            if (res.ok) pane.selectedUris = [res.uri];
            else if (res.error === "PWD_NEEDED" || res.error === "ERR_PWD_WRONG")
                openDialog({ mode: "unlock", title: I18n.t("ARCHIVE_LOCKED"), entry: entry });
        });
    }
    function promptCompress(): void {
        const sel = selectedUris();
        if (sel.length === 0) { win.showToast(I18n.t("NO_FILE_SELECTED"), true); return; }
        const e = activePane.entries.find(x => x.uri === sel[0]);
        const name = sel.length > 1 ? locationLabel(activePane.uri) : e.isDir ? e.name : e.name.replace(/(.)\.[^.]*$/, "$1");
        openDialog({ mode: "compress", title: I18n.t("COMPRESS"), value: name.replace(/^\.+|\//g, "") || "archive", parentUri: activePane.uri, files: sel });
    }
    property string archiveKind: ".zip"

    // ---- Opérations ---------------------------------------------------------
    Process {
        id: opProc
        stdinEnabled: win.opInput !== ""
        stdout: SplitParser { onRead: line => win.onOpLine(line) }
        stderr: SplitParser { onRead: line => console.warn("files:", line) }
        onStarted: if (win.opInput !== "") write(win.opInput)
        onExited: (code, status) => win.onOpExit(code)
    }
    function onOpLine(line) {
        let o;
        try { o = JSON.parse(line); } catch (e) { return; }
        if (o.progress) {
            win.opHasProgress = true;
            win.opDone = o.progress.done ?? 0;
            win.opTotal = o.progress.total ?? 0;
            win.opUnit = o.progress.unit ?? "bytes";
            if (o.progress.label) win.opKind = o.progress.label;
        } else if (Object.prototype.hasOwnProperty.call(o, "ok")) {
            win.opResult = o;
        }
    }
    function onOpExit(code) {
        win.busy = false;
        const res = win.opResult ?? { ok: false, error: I18n.t("ERR_UNKNOWN") };
        if (res.cancelled) win.showToast(I18n.t("OPERATION_CANCELLED"), false);
        else if (res.error === "PWD_NEEDED") {}      // it is asked for
        else if (!res.ok) win.showToast(I18n.t(res.error || "") || I18n.t("ERR_OPERATION"), true);
        else if (win.opLabel !== "") win.showToast(win.opLabel, false);
        const after = win.opAfter;
        win.opAfter = null;
        win.opLabel = "";
        win.opKind = "";
        win.opCancelling = false;
        win.opHasProgress = false;
        win.opDone = 0;
        win.opTotal = 0;
        win.opInput = "";
        win.opResult = null;
        if (after) after(res);
        ShellState.filesVersion++;
        placesCmd.run([win.helper, "places"]);
    }
    function opProgressText(): string {
        return ({ copy: I18n.t("COPY"), move: I18n.t("MOVE"), trash: I18n.t("TRASH"), remove: I18n.t("DELETE"), empty: I18n.t("EMPTY_TRASH") })[win.opKind] ?? I18n.t("OPERATION_RUNNING");
    }
    function opProgressValue(): string {
        if (win.opTotal <= 0) return "";
        const done = Math.min(win.opDone, win.opTotal);
        return win.opUnit === "items" ? done + "/" + win.opTotal : FileInfo.humanSize(done) + " / " + FileInfo.humanSize(win.opTotal);
    }
    function requestCancel(): void {
        if (!win.busy || win.opCancelling) return;
        win.confirmReq = {
            title: I18n.t("CANCEL_OPERATION"),
            text: I18n.t("OPERATION_RUNNING"),
            button: I18n.t("CANCEL"), safe: false,
            action: () => win.cancelOp()
        };
    }
    function cancelOp(): void {
        if (!win.busy) return;
        win.opCancelling = true;
        opProc.signal(15);
    }
    Connections {
        target: ShellState
        enabled: win.open
        function onFilesVersionChanged(): void {
            if (paneA.uri !== "") paneA.refresh();
            if (win.isSplit && paneB.uri !== "") paneB.refresh();
        }
    }
    function runOp(args: var, stdinData: string, okMsg: string, after: var): void {
        if (win.busy) { win.showToast(I18n.t("OPERATION_RUNNING"), true); return; }
        win.busy = true;
        win.opLabel = okMsg ?? "";
        win.opAfter = after ?? null;
        win.opResult = null;
        win.opHasProgress = false;
        win.opDone = 0;
        win.opTotal = 0;
        win.opUnit = "bytes";
        win.opKind = args[1] ?? "";
        win.opCancelling = false;
        win.opInput = stdinData ?? "";
        opProc.command = args;
        opProc.running = true;
    }
    function selectedUris(): var {
        return win.activePane ? win.activePane.selectedUris.slice() : [];
    }
    function actionCopy(cut: bool): void {
        const sel = selectedUris();
        if (sel.length === 0) { win.showToast(I18n.t("NO_FILE_SELECTED"), true); return; }
        ShellState.fileClip = sel;
        ShellState.fileClipMode = cut ? "cut" : "copy";
        win.showToast(cut ? I18n.t("X_ITEMS_CUT", [sel.length]) : I18n.t("X_ITEMS_COPIED", [sel.length]), false);
    }
    function actionPaste(): void {
        if (ShellState.fileClip.length === 0) { win.showToast(I18n.t("CLIPBOARD_EMPTY"), true); return; }
        const dest = activePane.uri;
        const move = ShellState.fileClipMode === "cut";
        const items = ShellState.fileClip.slice();
        runOp([helper, move ? "move" : "copy", dest].concat(items), "", move ? I18n.t("ITEMS_MOVED") : I18n.t("ITEMS_COPIED"), res => {
            if (res.ok && move) { ShellState.fileClip = []; ShellState.fileClipMode = ""; }
        });
    }
    function actionTransfer(move: bool): void {
        if (!isSplit) { win.showToast(I18n.t("ERR_NEEDS_TWO_PANES"), true); return; }
        const sel = selectedUris();
        if (sel.length === 0) { win.showToast(I18n.t("NO_FILE_SELECTED"), true); return; }
        const dest = otherPane.uri;
        if (!dest) return;
        runOp([helper, move ? "move" : "copy", dest].concat(sel), "",
              move ? I18n.t("ITEMS_MOVED_OTHER_PANE") : I18n.t("ITEMS_COPIED_OTHER_PANE"));
    }
    function actionRefresh(): void {
        if (activePane && activePane.uri !== "") activePane.refresh();
    }
    function actionDelete(): void {
        const sel = selectedUris();
        if (sel.length === 0) { win.showToast(I18n.t("NO_FILE_SELECTED"), true); return; }
        const inTrash = activePane.uri.startsWith("trash:///");
        if (inTrash) {
            confirmReq = {
                title: I18n.t("DELETE_FOREVER_ASK"),
                text: I18n.t("X_ITEMS_DELETE_HINT", [sel.length]),
                button: I18n.t("DELETE"),
                action: () => runOp([helper, "remove"].concat(sel), "", I18n.t("ITEMS_DELETED"))
            };
            return;
        }
        runOp([helper, "trash"].concat(sel), "", I18n.t("ITEMS_TRASHED"));
    }
    function actionEmptyTrash(): void {
        if (!activePane || !activePane.uri.startsWith("trash:///")) return;
        if (activePane.entries.length === 0) { win.showToast(I18n.t("EMPTY"), true); return; }
        confirmReq = {
            title: I18n.t("TRASH_EMPTY_ASK"),
            text: I18n.t("DELETE_FOREVER_HINT"),
            button: I18n.t("EMPTY_TRASH"),
            action: () => runOp([helper, "empty-trash"], "", I18n.t("TRASH_EMPTIED"))
        };
    }
    function columnEnabled(key: string): bool {
        const parts = (Settings.data.filesColumns ?? "").split(",");
        return parts.includes(key);
    }
    function toggleColumn(key: string): void {
        const order = win.fileColumnDefs.map(c => c.key);
        const parts = (Settings.data.filesColumns ?? "").split(",").filter(c => order.includes(c));
        const i = parts.indexOf(key);
        if (i >= 0) parts.splice(i, 1); else parts.push(key);
        Settings.data.filesColumns = order.filter(k => parts.includes(k)).join(",");
    }
    function actionOpenSelected(): void {
        const sel = selectedUris();
        if (sel.length === 0 || !activePane) return;
        const e = activePane.entries.find(x => x.uri === sel[0]);
        if (e) openEntry(e, activePane);
    }
    function openEntry(entry, pane): void {
        if (!entry) return;
        if (entry.isDir) { pane.navigate(entry.uri, true); return; }
        Quickshell.execDetached([helper, "open", entry.uri]);
    }

    // ---- Dialogues ----------------------------------------------------------
    function openDialog(d): void {
        columnsOpen = false;
        viewMenuOpen = false;
        dialog = d;
        dialogField.text = d.value ?? "";
        dialogPwd.text = "";
        Qt.callLater(() => (d.mode === "unlock" ? dialogPwd : dialogField).input.forceActiveFocus());
    }
    function submitDialog(): void {
        const d = dialog;
        if (!d) return;
        if (d.mode === "unlock") {
            if (dialogPwd.text === "") return;
            dialog = null;
            extract(d.entry, dialogPwd.text);
            return;
        }
        const value = dialogField.text.trim();
        if (value === "") return;
        if (d.mode === "mkdir") runOp([helper, "mkdir", d.parentUri, value], "", I18n.t("FOLDER_CREATED"));
        else if (d.mode === "touch") runOp([helper, "touch", d.parentUri, value], "", I18n.t("FILE_CREATED"));
        else if (d.mode === "compress") {
            const pane = activePane;
            runOp([archiver, "create", d.parentUri, value.replace(/\//g, "-") + archiveKind].concat(d.files), (archiveKind === ".tar.gz" ? "" : dialogPwd.text) + "\n",
                  I18n.t("ARCHIVE_CREATED"), res => { if (res.ok) pane.selectedUris = [res.uri]; });
        }
        else if (d.mode === "rename") runOp([helper, "rename", d.target, value], "", I18n.t("RENAMED"));
        dialog = null;
    }
    function promptNewFolder(): void {
        if (!activePane || activePane.uri === "") return;
        openDialog({ mode: "mkdir", title: I18n.t("FOLDER_NEW"), value: I18n.t("FOLDER_NEW"), parentUri: activePane.uri });
    }
    function promptNewFile(): void {
        if (!activePane || activePane.uri === "") return;
        openDialog({ mode: "touch", title: I18n.t("FILE_NEW"), value: I18n.t("FILE_NEW_NAME") + ".txt", parentUri: activePane.uri });
    }
    function promptRename(): void {
        const sel = selectedUris();
        if (sel.length !== 1 || !activePane) { win.showToast(I18n.t("ERR_SELECT_ONE"), true); return; }
        const e = activePane.entries.find(x => x.uri === sel[0]);
        if (e) openDialog({ mode: "rename", title: I18n.t("RENAME"), value: e.name, target: e.uri });
    }

    // ---- Partage réseau -----------------------------------------------------
    function schemeUri(): string {
        const f = shareForm;
        const host = (f.host ?? "").trim();
        if (host === "") return "";
        const user = (f.user ?? "").trim();
        const auth = user !== "" ? encodeURIComponent(user) + "@" : "";
        let path = (f.path ?? "").trim().replace(/^\/+/, "").replace(/\/+$/, "");
        const encPath = path.split("/").filter(x => x !== "").map(x => encodeURIComponent(x)).join("/");
        return f.scheme + "://" + auth + host + (encPath !== "" ? "/" + encPath : "");
    }
    function setShare(key: string, value): void {
        const next = {};
        for (const k in shareForm) next[k] = shareForm[k];
        next[key] = value;
        shareForm = next;
        win.shareError = "";
    }
    function shareErrorText(err): string {
        const code = String(err ?? "").trim();
        if (code === "ERR_PWD_WRONG") return I18n.t("ERR_PWD_WRONG");
        if (code === "ERR_AUTH") return I18n.t("ERR_AUTH");
        if (code === "ERR_CONNECTION" || code === "") return I18n.t("ERR_CONNECTION");
        const e = code.toLowerCase();
        if (e.includes("password") || e.includes("credential") || e.includes("pwd")) return I18n.t("ERR_PWD_WRONG");
        if (e.includes("auth") || e.includes("permission") || e.includes("access denied") || e.includes("logon")) return I18n.t("ERR_AUTH");
        if (e.includes("refused") || e.includes("timed out") || e.includes("timeout") || e.includes("unreachable")
            || e.includes("route") || e.includes("resolve") || e.includes("host is down")) return I18n.t("ERR_CONNECTION");
        return I18n.t(code);
    }
    function openShareDialog(): void {
        shareForm = { scheme: "smb", host: "", path: "", user: "", password: "", domain: "", anonymous: false };
        shareBusy = false;
        shareError = "";
        shareOpen = true;
        sharePwd.pinnedReveal = false;
        Qt.callLater(() => shareHost.input.forceActiveFocus());
    }
    function submitMount(): void {
        if (win.shareBusy) return;
        const uri = schemeUri();
        if (uri === "") { win.shareError = I18n.t("ERR_SERVER_EMPTY"); return; }
        win.shareError = "";
        win.shareBusy = true;
        const opts = {
            user: (shareForm.user ?? "").trim(),
            password: shareForm.password ?? "",
            domain: (shareForm.domain ?? "").trim(),
            anonymous: !!shareForm.anonymous
        };
        runOp([helper, "mount", uri], JSON.stringify(opts) + "\n", "", res => {
            win.shareBusy = false;
            if (res.ok) {
                win.shareError = "";
                win.shareOpen = false;
                activePane.navigate(uri, true);
                win.showToast(I18n.t("SHARE_MOUNTED"), false);
            } else {
                win.shareError = win.shareErrorText(res.error);
            }
        });
    }
    function unmount(uri: string): void {
        runOp([helper, "unmount", uri], "", I18n.t("SHARE_DISCONNECTED"), () => {
            placesCmd.run([helper, "places"]);
        });
    }

    // ---- Menu contextuel ----------------------------------------------------
    function openContext(pane, entry, x: real, y: real): void {
        columnsOpen = false;
        viewMenuOpen = false;
        contextMenu = { pane: pane, entry: entry, x: Math.min(x, card.width - 220), y: y };
    }

    // Files dropped on a pane, from here or from another application: asks what to do with them.
    function dropped(uris: var, dest: string, x: real, y: real): void {
        const folder = u => u.replace(/\/+$/, "").replace(/\/[^\/]*$/, ""), to = dest.replace(/\/+$/, "");
        const items = uris.filter(u => u.replace(/\/+$/, "") !== to && folder(u) !== to);
        if (items.length === 0 || !to || to.startsWith("trash:")) return;
        contextMenu = { drop: items, dest: dest, x: Math.min(x, card.width - 220), y: Math.min(y, card.height - 90) };
    }
    function dropDone(move: bool): void {
        const m = contextMenu;
        contextMenu = null;
        runOp([helper, move ? "move" : "copy", m.dest].concat(m.drop), "", I18n.t(move ? "ITEMS_MOVED" : "ITEMS_COPIED"));
    }

    // ---- Clavier ------------------------------------------------------------
    function handleKey(event): void {
        if (!open) return;
        if (contextMenu) {
            if (event.key === Qt.Key_Escape) { contextMenu = null; event.accepted = true; }
            return;
        }
        if (columnsOpen) {
            if (event.key === Qt.Key_Escape) { columnsOpen = false; event.accepted = true; }
            return;
        }
        if (viewMenuOpen) {
            if (event.key === Qt.Key_Escape) { viewMenuOpen = false; event.accepted = true; }
            return;
        }
        if (dialog) {
            if (event.key === Qt.Key_Escape) { dialog = null; event.accepted = true; }
            return;
        }
        if (confirmReq) {
            if (event.key === Qt.Key_Escape) { confirmReq = null; event.accepted = true; }
            else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) { const a = confirmReq.action; confirmReq = null; if (a) a(); event.accepted = true; }
            return;
        }
        if (shareOpen) {
            if (event.key === Qt.Key_Escape && !shareBusy) { shareOpen = false; event.accepted = true; }
            return;
        }
        if (paneA.editing || paneB.editing) return;
        const ctrl = (event.modifiers & Qt.ControlModifier) !== 0;
        const alt = (event.modifiers & Qt.AltModifier) !== 0;
        const shift = (event.modifiers & Qt.ShiftModifier) !== 0;
        const key = event.key;
        if (key === Qt.Key_Escape) { win.close(); event.accepted = true; return; }
        if (ctrl && key === Qt.Key_T) { win.newTab(activePane.uri || homeUri); event.accepted = true; return; }
        if (ctrl && key === Qt.Key_W) { win.closeTab(win.tabIndex); event.accepted = true; return; }
        if (ctrl && key === Qt.Key_L) { activePane.focusLocation(); event.accepted = true; return; }
        if (ctrl && key === Qt.Key_H) { activePane.showHidden = !activePane.showHidden; activePane.refresh(); event.accepted = true; return; }
        if (ctrl && key === Qt.Key_A) { activePane.selectAll(); event.accepted = true; return; }
        if (ctrl && key === Qt.Key_C) { win.actionCopy(false); event.accepted = true; return; }
        if (ctrl && key === Qt.Key_X) { win.actionCopy(true); event.accepted = true; return; }
        if (ctrl && key === Qt.Key_V) { win.actionPaste(); event.accepted = true; return; }
        if (ctrl && shift && key === Qt.Key_N) { win.promptNewFolder(); event.accepted = true; return; }
        if (ctrl && key === Qt.Key_N) { win.promptNewFile(); event.accepted = true; return; }
        if (key === Qt.Key_F2) { win.promptRename(); event.accepted = true; return; }
        if (key === Qt.Key_Delete) { win.actionDelete(); event.accepted = true; return; }
        if (key === Qt.Key_F3) { Settings.data.filesPeek = !Settings.data.filesPeek; event.accepted = true; return; }
        if (key === Qt.Key_F5) { win.actionRefresh(); event.accepted = true; return; }
        if (alt && key === Qt.Key_Left) { activePane.goBack(); event.accepted = true; return; }
        if (alt && key === Qt.Key_Right) { activePane.goForward(); event.accepted = true; return; }
        if (alt && key === Qt.Key_Up) { activePane.goUp(); event.accepted = true; return; }
        if (key === Qt.Key_Space) { activePane.toggleCursor(); event.accepted = true; return; }
        if (activePane.moveKey(key, event.modifiers)) { event.accepted = true; return; }
        if (key === Qt.Key_Return || key === Qt.Key_Enter) { win.actionOpenSelected(); event.accepted = true; return; }
    }

    // ---- Composants ---------------------------------------------------------
    component NavButton: MouseArea {
        id: nb
        property string glyph: ""
        property string tip: ""
        property bool enabled: true
        width: 30; height: 30
        hoverEnabled: true
        cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
        opacity: enabled ? 1 : 0.35
        Rectangle {
            anchors.fill: parent
            radius: 8
            color: nb.containsMouse && nb.enabled ? Theme.surfaceHi : "transparent"
        }
        Text {
            anchors.centerIn: parent
            text: nb.glyph
            color: Theme.fg
            font.family: Theme.iconFont
            font.pixelSize: 16
        }
    }

    component ToolButton: MouseArea {
        id: tb
        property string icon: ""
        property string label: ""
        property bool primary: false
        property bool active: false
        property bool enabled: true
        implicitWidth: label !== "" ? row.implicitWidth + 20 : 34
        implicitHeight: 32
        hoverEnabled: true
        cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
        opacity: enabled ? 1 : 0.4
        Rectangle {
            anchors.fill: parent
            radius: 8
            color: tb.primary ? Theme.accentOn(QsWindow.window?.screen?.name ?? "") : (tb.active ? Theme.accentSoftOn(QsWindow.window?.screen?.name ?? "") : tb.containsMouse && tb.enabled ? Theme.surfaceHi : Theme.surface)
            border.width: 1
            border.color: tb.primary ? "transparent" : (tb.active ? Theme.accentLineOn(QsWindow.window?.screen?.name ?? "") : Theme.border)
            scale: tb.pressed ? 0.95 : 1
            Behavior on color { ColorAnimation { duration: Animations.fast } }
            Behavior on scale {
                enabled: Animations.animOn
                SpringAnimation { spring: 5 * Animations.sk; damping: Math.min(1, 0.3 * Animations.dk) }
            }
        }
        Row {
            id: row
            anchors.centerIn: parent
            spacing: 6
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: tb.icon
                color: tb.primary ? Theme.accentInk : (tb.active ? Theme.accentOn(QsWindow.window?.screen?.name ?? "") : Theme.fg)
                font.family: Theme.iconFont
                font.pixelSize: 15
            }
            Text {
                visible: tb.label !== ""
                anchors.verticalCenter: parent.verticalCenter
                text: tb.label
                color: tb.primary ? Theme.accentInk : Theme.fg
                font.family: Theme.font
                font.pixelSize: Theme.fontSize - 2
                font.weight: Font.DemiBold
            }
        }
    }

    component FilePane: Rectangle {
        id: pane
        property var manager: null
        property var overlay: null
        property string uri: ""
        property var history: []
        property int histIndex: -1
        property var entries: []
        QtObject {
            id: selStore
            property var selected: []
            property int cursor: -1
        }
        property alias selectedUris: selStore.selected
        property alias cursorIndex: selStore.cursor
        property bool showHidden: false
        property string filterText: ""
        property bool loading: false
        property string errorText: ""
        property real fsSize: 0
        property real fsFree: 0
        property bool active: false
        property string side: "left"

        readonly property bool editing: locField.input.activeFocus || filterField.input.activeFocus
        readonly property bool gridMode: Settings.data.filesView !== "details"
        readonly property bool largeIcons: Settings.data.filesView === "large"
        readonly property var columnDefs: manager ? manager.fileColumnDefs : []
        readonly property var columnList: (Settings.data.filesColumns ?? "").split(",")
        readonly property var visibleColumns: {
            const shown = new Set(columnList);
            return columnDefs.filter(c => shown.has(c.key));
        }
        readonly property real nameMin: 160
        readonly property real tableWidth: {
            let w = 16 + 22 + nameMin + 8 * (1 + visibleColumns.length);
            for (const c of visibleColumns) w += c.width;
            return w;
        }
        readonly property var view: viewLoader.item
        readonly property string title: manager ? manager.locationLabel(uri) : ""
        readonly property string locationText: manager ? manager.formatLocation(uri) : ""
        readonly property var shown: {
            const q = filterText.trim().toLowerCase();
            if (q === "") return entries;
            return entries.filter(e => ((e.displayName || e.name || "").toLowerCase().includes(q)));
        }
        readonly property real selSize: {
            let s = 0;
            for (const e of entries) if (selectedUris.includes(e.uri) && !e.isDir) s += (e.size || 0);
            return s;
        }

        radius: Theme.radius
        color: active ? Theme.surfaceHi : Theme.surface
        border.width: 1
        border.color: active ? Theme.accentLineOn(QsWindow.window?.screen?.name ?? "") : Theme.border
        clip: true

        function snapshot(): var {
            return {
                uri: uri,
                history: history.slice(),
                histIndex: histIndex,
                showHidden: showHidden,
                filterText: filterText
            };
        }
        function restore(s): void {
            if (!s) return;
            uri = s.uri || "";
            history = (s.history ?? []).slice();
            histIndex = s.histIndex ?? 0;
            showHidden = !!s.showHidden;
            filterText = s.filterText ?? "";
            filterField.text = filterText;
            locField.text = locationText;
            selectedUris = [];
            cursorIndex = -1;
            errorText = "";
            if (history.length === 0 || histIndex < 0) navigate(uri, true);
            else refresh();
        }
        function clear(): void {
            uri = ""; history = []; histIndex = -1; entries = []; selectedUris = [];
            filterText = ""; filterField.text = ""; locField.text = ""; errorText = ""; loading = false;
        }
        function navigate(u: string, push: bool): void {
            if (!u || u === "") return;
            errorText = "";
            selectedUris = [];
            cursorIndex = -1;
            filterText = "";
            filterField.text = "";
            if (push) {
                history = history.slice(0, histIndex + 1);
                if (history[histIndex] !== u) {
                    history.push(u);
                    histIndex = history.length - 1;
                }
            }
            uri = u;
            locField.text = manager ? manager.formatLocation(u) : u;
            refresh();
            if (manager) manager.onPaneNavigated(pane);
        }
        function refresh(): void {
            if (uri === "" || !manager) return;
            loading = true;
            listProc.run([manager.helper, "list", uri].concat(showHidden ? ["--hidden"] : []));
        }
        function goBack(): void {
            if (histIndex <= 0) return;
            histIndex -= 1;
            navigate(history[histIndex], false);
        }
        function goForward(): void {
            if (histIndex >= history.length - 1) return;
            histIndex += 1;
            navigate(history[histIndex], false);
        }
        function goUp(): void {
            const parent = parentUri;
            if (parent && parent !== "trash:///") navigate(parent, true);
        }
        function focusLocation(): void {
            locField.input.forceActiveFocus();
            locField.input.selectAll();
        }
        function nameWidth(total: real): real {
            let rest = 22 + 8 * (1 + visibleColumns.length);
            for (const c of visibleColumns) rest += c.width;
            return Math.max(nameMin, total - rest);
        }
        function columnText(key: string, e): string {
            if (!e) return "";
            if (key === "size") return e.isDir ? "" : FileInfo.humanSize(e.size);
            if (key === "extension") return FileInfo.extensionFor(e);
            if (key === "type") return FileInfo.typeFor(e);
            if (key === "mime") return e.mime || "";
            if (key === "permissions") return e.permissions || "";
            if (key === "mode") return e.modeOctal || "";
            if (key === "owner") return e.owner || (e.uid ? String(e.uid) : "—");
            if (key === "group") return e.group || (e.gid ? String(e.gid) : "—");
            if (key === "uid") return e.uid !== undefined ? String(e.uid) : "";
            if (key === "gid") return e.gid !== undefined ? String(e.gid) : "";
            if (key === "links") return e.links !== undefined ? String(e.links) : "";
            if (key === "modified") return FileInfo.formatDate(e.mtime);
            if (key === "created") return FileInfo.formatDate(e.created);
            if (key === "accessed") return FileInfo.formatDate(e.accessed);
            if (key === "changed") return FileInfo.formatDate(e.changed);
            if (key === "target") return FileInfo.targetFor(e);
            if (key === "inode") return e.inode ? String(e.inode) : "";
            return "";
        }
        function selectAll(): void { if (view) view.selectAll(); }
        function selectOnly(i: int): void { if (view) view.moveTo(i, 0); }
        function moveKey(key: int, mods: int): bool { return view ? view.key(key, mods) : false; }
        function toggleCursor(): void { if (cursorIndex >= 0 && view) view.toggle(cursorIndex); }

        property string parentUri: ""
        property bool phoneRetried: false

        Process {
            id: listProc
            property var targetPane: pane
            function run(args) {
                if (running) running = false;
                command = args;
                running = true;
            }
            stdout: StdioCollector {
                onStreamFinished: {
                    pane.loading = false;
                    let res = {};
                    try { res = JSON.parse(text.trim()); } catch (e) { res = { ok: false, error: I18n.t("ERR_FILES_BAD_ANSWER") }; }
                    if (!res.ok && pane.manager && pane.manager.onPhone(pane.uri) && !pane.phoneRetried) {
                        // The daemon was restarted since: its folder has to be opened again.
                        pane.phoneRetried = true;
                        pane.manager.openPhone(pane, pane.uri);
                        return;
                    }
                    pane.phoneRetried = false;
                    if (!res.ok) {
                        pane.errorText = I18n.t(res.error || "") || I18n.t("ERR_FOLDER_OPEN");
                        pane.entries = [];
                        return;
                    }
                    pane.errorText = "";
                    pane.uri = res.uri || pane.uri;
                    // Above the phone's root there is only the daemon's own folder.
                    pane.parentUri = pane.manager && pane.manager.onPhone(res.parent + "/") && !pane.manager.onPhone(res.parent) ? "" : res.parent || "";
                    pane.entries = res.entries || [];
                    pane.fsSize = res.fsSize || 0;
                    pane.fsFree = res.fsFree || 0;
                    locField.text = pane.manager ? pane.manager.formatLocation(pane.uri) : pane.uri;
                    // garde seulement les sélections encore présentes
                    const alive = new Set(pane.entries.map(e => e.uri));
                    pane.selectedUris = pane.selectedUris.filter(u => alive.has(u));
                    if (pane.cursorIndex >= pane.shown.length) pane.cursorIndex = pane.shown.length - 1;
                    if (pane.manager) {
                        pane.manager.onPaneNavigated(pane);
                        pane.manager.askAboutArchive(pane);
                    }
                }
            }
        }

        onActiveChanged: if (active) { /* l'anneau de bord suffit */ }

        // Barre de navigation
        Item {
            id: navBar
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.topMargin: 8
            anchors.leftMargin: 8
            anchors.rightMargin: 8
            height: 36

            NavButton { id: backBtn; glyph: "󰁍"; enabled: pane.histIndex > 0; onClicked: pane.goBack() }
            NavButton { id: fwdBtn; anchors.left: backBtn.right; glyph: "󰁔"; enabled: pane.histIndex < pane.history.length - 1; onClicked: pane.goForward() }
            NavButton { id: upBtn; anchors.left: fwdBtn.right; glyph: "󰁝"; enabled: pane.parentUri !== ""; onClicked: pane.goUp() }

            NavButton {
                id: hiddenBtn
                anchors.right: parent.right
                glyph: pane.showHidden ? "󰈉" : "󰈈"
                onClicked: { pane.showHidden = !pane.showHidden; pane.refresh(); }
            }
            CcField {
                id: filterField
                anchors.right: hiddenBtn.left
                anchors.rightMargin: 4
                width: 128
                height: 30
                placeholder: I18n.t("FILTER_PLACEHOLDER")
                input.onTextChanged: if (pane.filterText !== input.text) pane.filterText = input.text
            }
            CcField {
                id: locField
                anchors.left: upBtn.right
                anchors.leftMargin: 6
                anchors.right: filterField.left
                anchors.rightMargin: 6
                height: 30
                placeholder: I18n.t("PATH_PLACEHOLDER")
                onAccepted: t => { pane.navigate(pane.manager ? pane.manager.typedLocation(t.trim()) : t.trim(), true); if (pane.manager) pane.manager.focusRoot(); }
            }
        }

        // Liste détaillée ou grille d'icônes
        Loader {
            id: viewLoader
            anchors.top: navBar.bottom
            anchors.topMargin: 6
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: statusBar.top
            anchors.leftMargin: 6
            anchors.rightMargin: 6
            sourceComponent: pane.gridMode ? gridComp : detailsComp
        }

        Component {
            id: detailsComp
            Flickable {
                id: detailsFlick
                anchors.fill: parent
                clip: true
                contentWidth: Math.max(width, pane.tableWidth)
                function selectAll(): void { fileList.selectAll(); }
                function moveTo(i: int, mods: int): void { fileList.moveTo(i, mods); }
                function key(k: int, mods: int): bool { return fileList.key(k, mods); }
                function toggle(i: int): void { fileList.toggle(i); }
                contentHeight: height
                flickableDirection: Flickable.HorizontalFlick
                boundsBehavior: Flickable.StopAtBounds
                ScrollBar.horizontal: ScrollBar {
                    z: 10
                    policy: ScrollBar.AlwaysOn
                    visible: detailsFlick.contentWidth > detailsFlick.width
                }
                WheelHandler {
                    acceptedModifiers: Qt.ShiftModifier
                    onWheel: event => {
                        const most = Math.max(0, detailsFlick.contentWidth - detailsFlick.width);
                        const step = event.angleDelta.x !== 0 ? event.angleDelta.x : event.angleDelta.y;
                        detailsFlick.contentX = Math.max(0, Math.min(most, detailsFlick.contentX - step / 2));
                    }
                }
                Item {
                    width: detailsFlick.contentWidth
                    height: detailsFlick.height
                    // En-tête des colonnes
                    Rectangle {
                        id: columns
                        anchors.top: parent.top
                        anchors.left: parent.left
                        anchors.right: parent.right
                        height: 24
                        radius: 6
                        color: Qt.rgba(1, 1, 1, 0.03)
                        Row {
                            id: headerRow
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.leftMargin: 8
                            anchors.rightMargin: 8
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 8
                            Item { width: 22; height: 1 }
                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                width: pane.nameWidth(headerRow.width)
                                text: I18n.t("NAME")
                                elide: Text.ElideRight
                                color: Theme.fgDim
                                font.family: Theme.font
                                font.pixelSize: Theme.fontSize - 3
                                font.weight: Font.DemiBold
                            }
                            Repeater {
                                model: pane.visibleColumns
                                delegate: Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: modelData.width
                                    horizontalAlignment: modelData.right ? Text.AlignRight : Text.AlignLeft
                                    text: I18n.t(modelData.label)
                                    elide: Text.ElideRight
                                    color: Theme.fgDim
                                    font.family: Theme.font
                                    font.pixelSize: Theme.fontSize - 3
                                    font.weight: Font.DemiBold
                                }
                            }
                        }
                    }
                    // Liste des fichiers
                    SelectableList {
                        id: fileList
                        anchors.top: columns.bottom
                        anchors.topMargin: 4
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.bottom: parent.bottom
                        items: pane.shown
                        store: selStore
                        iconWidth: 34
                        touch: Theme.touch
                        selectedColor: Theme.accentSoftOn(QsWindow.window?.screen?.name ?? "")
                        hoverColor: Theme.surfaceHi
                        lineColor: Theme.accentLineOn(QsWindow.window?.screen?.name ?? "")
                        showCursor: pane.active
                        carries: true
                        dropOn: e => e.isDir
                        onDropped: (uris, item, x, y) => {
                            const p = fileList.mapToItem(pane.overlay, x, y);
                            pane.manager?.setActivePane(pane.side);
                            pane.manager?.dropped(uris, item ? item.uri : pane.uri, p.x, p.y);
                        }
                        onTouched: {
                            if (!pane.manager) return;
                            pane.manager.setActivePane(pane.side);
                            pane.manager.focusRoot();
                        }
                        onOpened: e => pane.manager?.openEntry(e, pane)
                        onMenuAsked: (e, x, y) => {
                            const p = fileList.mapToItem(pane.overlay, x, y);
                            pane.manager?.openContext(pane, e, p.x, p.y);
                        }
                        row: Item {
                            id: detailRowRoot
                            readonly property var entry: modelData
                            Row {
                                id: detailRow
                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.leftMargin: 8
                                anchors.rightMargin: 8
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: 8
                                Item {
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: 22; height: 22
                                    FileThumb {
                                        anchors.fill: parent
                                        entry: detailRowRoot.entry
                                        large: false
                                        glyphSize: 17
                                    }
                                }
                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: pane.nameWidth(detailRow.width)
                                    text: detailRowRoot.entry.displayName || detailRowRoot.entry.name
                                    elide: Text.ElideMiddle
                                    color: Theme.fg
                                    font.family: Theme.font
                                    font.pixelSize: Theme.fontSize - 1
                                }
                                Repeater {
                                    model: pane.visibleColumns
                                    delegate: Text {
                                        anchors.verticalCenter: parent.verticalCenter
                                        width: modelData.width
                                        horizontalAlignment: modelData.right ? Text.AlignRight : Text.AlignLeft
                                        text: pane.columnText(modelData.key, detailRowRoot.entry)
                                        elide: Text.ElideRight
                                        color: Theme.fgDim
                                        font.family: Theme.font
                                        font.pixelSize: modelData.key.indexOf("modified") >= 0 || modelData.key === "created" || modelData.key === "accessed" || modelData.key === "changed" ? Theme.fontSize - 3 : Theme.fontSize - 2
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }

        Component {
            id: gridComp
            SelectableGrid {
                id: fileGrid
                anchors.fill: parent
                items: pane.shown
                store: selStore
                cellWidth: pane.largeIcons ? 138 : 108
                cellHeight: pane.largeIcons ? 146 : 78
                spacing: pane.largeIcons ? 8 : 4
                touch: Theme.touch
                selectedColor: Theme.accentSoftOn(QsWindow.window?.screen?.name ?? "")
                hoverColor: Theme.surfaceHi
                lineColor: Theme.accentLineOn(QsWindow.window?.screen?.name ?? "")
                showCursor: pane.active
                carries: true
                dropOn: e => e.isDir
                onDropped: (uris, item, x, y) => {
                    const p = fileGrid.mapToItem(pane.overlay, x, y);
                    pane.manager?.setActivePane(pane.side);
                    pane.manager?.dropped(uris, item ? item.uri : pane.uri, p.x, p.y);
                }
                onTouched: {
                    if (!pane.manager) return;
                    pane.manager.setActivePane(pane.side);
                    pane.manager.focusRoot();
                }
                onOpened: e => pane.manager?.openEntry(e, pane)
                onMenuAsked: (e, x, y) => {
                    const p = fileGrid.mapToItem(pane.overlay, x, y);
                    pane.manager?.openContext(pane, e, p.x, p.y);
                }
                cell: Item {
                    id: gridCell
                    readonly property bool large: pane.largeIcons
                    Rectangle {
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: gridCell.large ? 8 : 4
                        width: gridCell.large ? 104 : 46
                        height: gridCell.large ? 92 : 44
                        radius: gridCell.large ? 10 : 7
                        color: Qt.rgba(1, 1, 1, 0.04)
                        border.width: 1
                        border.color: Theme.border
                        FileThumb {
                            anchors.fill: parent
                            anchors.margins: 2
                            entry: modelData
                            large: gridCell.large
                        }
                    }
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: gridCell.large ? 104 : 52
                        width: parent.width - (gridCell.large ? 12 : 6)
                        horizontalAlignment: Text.AlignHCenter
                        text: modelData.displayName || modelData.name
                        wrapMode: gridCell.large ? Text.Wrap : Text.NoWrap
                        maximumLineCount: gridCell.large ? 2 : 1
                        elide: Text.ElideRight
                        color: Theme.fg
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSize - 2
                    }
                }
            }
        }

        // Vide / chargement / erreur
        Text {
            anchors.centerIn: parent
            visible: pane.loading
            text: "󰑓"
            color: Theme.accentOn(QsWindow.window?.screen?.name ?? "")
            font.family: Theme.iconFont
            font.pixelSize: 26
            RotationAnimation on rotation { running: pane.loading; loops: Animation.Infinite; from: 0; to: 360; duration: 900 }
        }
        Column {
            anchors.centerIn: parent
            width: Math.min(parent.width - 48, 360)
            spacing: 10
            visible: !pane.loading && pane.errorText !== ""
            Text { anchors.horizontalCenter: parent.horizontalCenter; text: "󰅖"; color: Theme.bad; font.family: Theme.iconFont; font.pixelSize: 28 }
            Text { width: parent.width; horizontalAlignment: Text.AlignHCenter; text: pane.errorText; color: Theme.fgDim; font.family: Theme.font; font.pixelSize: Theme.fontSize - 1; wrapMode: Text.WordWrap }
            CcButton { anchors.horizontalCenter: parent.horizontalCenter; text: I18n.t("RETRY"); onClicked: pane.refresh() }
        }
        Text {
            anchors.centerIn: parent
            visible: !pane.loading && pane.errorText === "" && pane.entries.length === 0
            text: I18n.t("FOLDER_EMPTY")
            color: Theme.fgDim
            font.family: Theme.font
            font.pixelSize: Theme.fontSize
        }

        // Clic sur le fond du panneau : désélectionne et active le panneau
        MouseArea {
            anchors.fill: parent
            z: -1
            acceptedButtons: Qt.LeftButton
            onClicked: {
                pane.selectedUris = [];
                if (pane.manager) pane.manager.setActivePane(pane.side);
            }
        }

        // Barre d'état du panneau
        Item {
            id: statusBar
            anchors.bottom: parent.bottom
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.leftMargin: 10
            anchors.rightMargin: 10
            height: 26
            Text {
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                text: pane.loading ? I18n.t("LOADING")
                    : (pane.shown.length + " " + (pane.shown.length === 1 ? I18n.t("ITEM_LOWER") : I18n.t("ITEMS_LOWER")))
                      + (pane.selectedUris.length > 0 ? " · " + pane.selectedUris.length + " " + I18n.t("SELECTED_LOWER") + (pane.selSize > 0 ? " (" + FileInfo.humanSize(pane.selSize) + ")" : "") : "")
                color: Theme.fgDim
                font.family: Theme.font
                font.pixelSize: Theme.fontSize - 3
            }
            Text {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                text: pane.fsSize > 0 ? I18n.t("X_FREE_OF_Y", [FileInfo.humanSize(pane.fsFree), FileInfo.humanSize(pane.fsSize)]) : ""
                color: Theme.fgDim
                font.family: Theme.font
                font.pixelSize: Theme.fontSize - 3
            }
        }
    }

    // ---- Interface ------------------------------------------------------------
    Glass {
        id: card
        strong: true
        framed: true
        anchors.fill: parent
        focus: true
        opacity: win.open ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Animations.med; easing.type: Easing.OutCubic } }
        Keys.onPressed: event => win.handleKey(event)

        // ---- En-tête
        Item {
            id: header
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.leftMargin: 18
            anchors.rightMargin: 14
            height: 48

            Row {
                anchors.verticalCenter: parent.verticalCenter
                spacing: 10
                Rectangle {
                    width: 30; height: 30; radius: 15
                    color: Theme.accentSoftOn(QsWindow.window?.screen?.name ?? "")
                    Text { anchors.centerIn: parent; text: "󰉋"; color: Theme.accentOn(QsWindow.window?.screen?.name ?? ""); font.family: Theme.iconFont; font.pixelSize: 16 }
                }
                Text { anchors.verticalCenter: parent.verticalCenter; text: I18n.t("FILES"); color: Theme.fg; font.family: Theme.font; font.pixelSize: Theme.fontSize + 3; font.weight: Font.DemiBold }
                Text { anchors.verticalCenter: parent.verticalCenter; visible: win.busy; text: "󰑓"; color: Theme.accentOn(QsWindow.window?.screen?.name ?? ""); font.family: Theme.iconFont; font.pixelSize: 15; RotationAnimation on rotation { running: win.busy; loops: Animation.Infinite; from: 0; to: 360; duration: 900 } }
                Text { anchors.verticalCenter: parent.verticalCenter; visible: win.busy && win.opLabel !== ""; text: win.opLabel; color: Theme.fgDim; font.family: Theme.font; font.pixelSize: Theme.fontSize - 2 }
            }

            WinButtons {
                anchors.right: closeBtn.left
                anchors.verticalCenter: parent.verticalCenter
                full: win.fullscreen
            }
            MouseArea {
                id: closeBtn
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                width: 34; height: 34
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: win.close()
                Rectangle { anchors.fill: parent; radius: 17; color: closeBtn.containsMouse ? Theme.surfaceHi : "transparent" }
                Text { anchors.centerIn: parent; text: "󰅖"; color: Theme.fg; font.family: Theme.iconFont; font.pixelSize: 17 }
            }
        }

        // ---- Progression des copies, déplacements et suppressions
        Item {
            id: opStrip
            anchors.top: header.bottom
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.leftMargin: 16
            anchors.rightMargin: 16
            height: visible ? 36 : 0
            visible: win.busy && win.opHasProgress
            clip: true
            Rectangle { anchors.fill: parent; radius: 9; color: Theme.surface; border.width: 1; border.color: Theme.border }
            Row {
                anchors.fill: parent
                anchors.leftMargin: 12
                anchors.rightMargin: 4
                spacing: 10
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    width: 150
                    elide: Text.ElideRight
                    text: win.opProgressText()
                    color: Theme.fg
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSize - 2
                    font.weight: Font.DemiBold
                }
                Item {
                    anchors.verticalCenter: parent.verticalCenter
                    width: Math.max(80, opStrip.width - 12 - 4 - 150 - 86 - 32 - 30)
                    height: 8
                    Rectangle { anchors.fill: parent; radius: 4; color: Theme.border }
                    Rectangle {
                        height: parent.height
                        radius: 4
                        width: win.opTotal > 0 ? Math.max(0, Math.min(1, win.opDone / win.opTotal)) * parent.width : 0
                        color: Theme.accentOn(QsWindow.window?.screen?.name ?? "")
                        Behavior on width { NumberAnimation { duration: Animations.fast } }
                    }
                }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    width: 86
                    horizontalAlignment: Text.AlignRight
                    text: win.opProgressValue()
                    color: Theme.fgDim
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSize - 2
                }
                ToolButton {
                    width: 32
                    icon: "󰅖"
                    label: ""
                    enabled: !win.opCancelling
                    onClicked: win.requestCancel()
                }
            }
        }

        // ---- Onglets
        Item {
            id: tabBar
            anchors.top: opStrip.bottom
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.leftMargin: 16
            anchors.rightMargin: 16
            height: 38

            ListView {
                id: tabList
                anchors.left: parent.left
                anchors.right: newTabBtn.left
                anchors.rightMargin: 6
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                orientation: ListView.Horizontal
                spacing: 4
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                model: win.tabs
                delegate: Rectangle {
                    id: tabItem
                    required property var modelData
                    required property int index
                    readonly property bool current: index === win.tabIndex
                    width: Math.min(220, tabLabel.implicitWidth + 56)
                    height: 34
                    radius: 9
                    color: current ? Theme.accentSoftOn(QsWindow.window?.screen?.name ?? "") : tabMouse.containsMouse ? Theme.surfaceHi : Theme.surface
                    border.width: 1
                    border.color: current ? Theme.accentLineOn(QsWindow.window?.screen?.name ?? "") : Theme.border
                    MouseArea {
                        id: tabMouse
                        anchors.fill: parent
                        acceptedButtons: Qt.LeftButton | Qt.MiddleButton
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: mouse => {
                            if (mouse.button === Qt.MiddleButton) win.closeTab(index);
                            else win.switchTab(index);
                        }
                    }
                    Row {
                        anchors.left: parent.left
                        anchors.leftMargin: 10
                        anchors.right: tabClose.left
                        anchors.rightMargin: 2
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 6
                        Text { anchors.verticalCenter: parent.verticalCenter; text: "󰉋"; color: current ? Theme.accentOn(QsWindow.window?.screen?.name ?? "") : Theme.fgDim; font.family: Theme.iconFont; font.pixelSize: 14 }
                        Text {
                            id: tabLabel
                            anchors.verticalCenter: parent.verticalCenter
                            width: Math.min(implicitWidth, 150)
                            text: modelData.title || I18n.t("FILES")
                            elide: Text.ElideMiddle
                            color: Theme.fg
                            font.family: Theme.font
                            font.pixelSize: Theme.fontSize - 1
                            font.weight: current ? Font.DemiBold : Font.Normal
                        }
                    }
                    MouseArea {
                        id: tabClose
                        anchors.right: parent.right
                        anchors.rightMargin: 4
                        anchors.verticalCenter: parent.verticalCenter
                        width: 22; height: 22
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: win.closeTab(index)
                        Rectangle { anchors.fill: parent; radius: 11; color: tabClose.containsMouse ? Theme.surfaceHi : "transparent" }
                        Text { anchors.centerIn: parent; text: "󰅖"; color: Theme.fgDim; font.family: Theme.iconFont; font.pixelSize: 11 }
                    }
                }
            }
            ToolButton {
                id: newTabBtn
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                icon: "󰐕"
                label: ""
                onClicked: win.newTab(win.activePane && win.activePane.uri !== "" ? win.activePane.uri : win.homeUri)
            }
        }

        // ---- Barre d'outils
        Item {
            id: toolbar
            anchors.top: tabBar.bottom
            anchors.topMargin: 8
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.leftMargin: 16
            anchors.rightMargin: 16
            implicitHeight: flow.implicitHeight
            height: implicitHeight

            Flow {
                id: flow
                width: parent.width
                spacing: 6
                ToolButton { icon: "󰕘"; label: I18n.t("TWO_PANES"); active: win.isSplit; primary: win.isSplit; onClicked: win.toggleSplit() }
                ToolButton { icon: "󰉋"; label: I18n.t("FOLDER_NEW"); onClicked: win.promptNewFolder() }
                ToolButton { icon: "󰈔"; label: I18n.t("FILE_NEW"); onClicked: win.promptNewFile() }
                ToolButton { icon: "󰆏"; label: I18n.t("COPY"); onClicked: win.actionCopy(false) }
                ToolButton { icon: "󰆐"; label: I18n.t("CUT"); onClicked: win.actionCopy(true) }
                ToolButton { icon: "󰆒"; label: I18n.t("PASTE"); enabled: ShellState.fileClip.length > 0; onClicked: win.actionPaste() }
                ToolButton { icon: "󰁔"; label: I18n.t("COPY_TO_OTHER"); enabled: win.isSplit; onClicked: win.actionTransfer(false) }
                ToolButton { icon: "󰑮"; label: I18n.t("MOVE_TO_OTHER"); enabled: win.isSplit; onClicked: win.actionTransfer(true) }
                ToolButton { icon: "󰏫"; label: I18n.t("RENAME"); onClicked: win.promptRename() }
                ToolButton { icon: "󰩹"; label: I18n.t("DELETE"); onClicked: win.actionDelete() }
                ToolButton { icon: "󰗄"; label: I18n.t("COMPRESS"); onClicked: win.promptCompress() }
                ToolButton { icon: "󰖟"; label: I18n.t("SHARE_NET"); onClicked: win.openShareDialog() }
                ToolButton { icon: "󰑓"; label: I18n.t("REFRESH"); onClicked: win.actionRefresh() }
                ToolButton { icon: "󱂫"; label: I18n.t("PREVIEW"); active: Settings.data.filesPeek; onClicked: Settings.data.filesPeek = !Settings.data.filesPeek }
                ToolButton {
                    id: viewBtn
                    icon: ({ details: "󰈛", small: "󰕚", large: "󰕛" })[Settings.data.filesView] ?? "󰈛"
                    label: I18n.t("VIEW") + " · " + I18n.t(({ details: "VIEW_DETAILS", small: "VIEW_SMALL", large: "VIEW_LARGE" })[Settings.data.filesView] ?? "VIEW_DETAILS")
                    active: win.viewMenuOpen
                    onClicked: {
                        const p = viewBtn.mapToItem(overlayLayer, 0, viewBtn.height + 4);
                        win.viewMenuX = p.x;
                        win.viewMenuY = p.y;
                        win.viewMenuOpen = !win.viewMenuOpen;
                        win.columnsOpen = false;
                    }
                }
                ToolButton {
                    id: columnsBtn
                    visible: Settings.data.filesView === "details"
                    icon: "󰕪"
                    label: I18n.t("COLUMNS")
                    active: win.columnsOpen
                    onClicked: {
                        const p = columnsBtn.mapToItem(overlayLayer, 0, columnsBtn.height + 4);
                        win.columnsX = p.x;
                        win.columnsY = p.y;
                        win.columnsOpen = !win.columnsOpen;
                        win.viewMenuOpen = false;
                    }
                }
                ToolButton {
                    icon: "󰩹"
                    label: I18n.t("EMPTY_TRASH")
                    visible: win.activePane && win.activePane.uri.startsWith("trash:///")
                    enabled: win.activePane && win.activePane.entries.length > 0
                    onClicked: win.actionEmptyTrash()
                }
            }
        }

        // ---- Contenu : barre latérale + panneaux
        Item {
            id: content
            anchors.top: toolbar.bottom
            anchors.topMargin: 8
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: statusRoot.top
            anchors.leftMargin: 16
            anchors.rightMargin: 16
            anchors.bottomMargin: 6

            // Barre latérale
            Rectangle {
                id: sidebar
                anchors.left: parent.left
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                width: 194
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

                        Text { leftPadding: 8; topPadding: 4; bottomPadding: 4; text: I18n.t("QUICK_ACCESS"); color: Theme.fgDim; font.family: Theme.font; font.pixelSize: Theme.fontSize - 3; font.weight: Font.DemiBold; font.capitalization: Font.AllUppercase; font.letterSpacing: 0.5 }
                        Repeater {
                            model: win.places
                            delegate: Rectangle {
                                id: sideItem
                                required property var modelData
                                readonly property bool cur: win.activePane && win.activePane.uri === modelData.uri
                                width: sideCol.width
                                height: 32
                                radius: 7
                                color: cur ? Theme.accentSoftOn(QsWindow.window?.screen?.name ?? "") : sideMouse.containsMouse ? Theme.surfaceHi : "transparent"
                                border.width: cur ? 1 : 0
                                border.color: Theme.accentLineOn(QsWindow.window?.screen?.name ?? "")
                                Row {
                                    anchors.left: parent.left
                                    anchors.leftMargin: 8
                                    anchors.verticalCenter: parent.verticalCenter
                                    spacing: 8
                                    Text {
                                        anchors.verticalCenter: parent.verticalCenter
                                        width: 18
                                        horizontalAlignment: Text.AlignHCenter
                                        text: ({ home: "󰋜", desktop: "󰍹", documents: "󰈙", download: "󰇚", music: "󰝚", pictures: "󰋩", videos: "󰕧", root: "󰋊", trash: "󰩹" })[modelData.id] ?? "󰉋"
                                        color: cur ? Theme.accentOn(QsWindow.window?.screen?.name ?? "") : Theme.fgDim
                                        font.family: Theme.iconFont
                                        font.pixelSize: 14
                                    }
                                    Text {
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: I18n.t(modelData.label)
                                        color: Theme.fg
                                        font.family: Theme.font
                                        font.pixelSize: Theme.fontSize - 1
                                        font.weight: cur ? Font.DemiBold : Font.Normal
                                    }
                                }
                                MouseArea {
                                    id: sideMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: if (win.activePane) win.activePane.navigate(modelData.uri, true)
                                }
                            }
                        }

                        Rectangle { width: parent.width; height: 1; color: Theme.border; visible: win.mounts.length > 0 || true }
                        Rectangle {
                            id: phoneItem
                            readonly property bool cur: win.activePane !== null && win.onPhone(win.activePane.uri + "/")
                            readonly property bool loading: win.phoneOpening && win.storage.state === "loading"
                            visible: Phone.linked
                            width: sideCol.width
                            height: 32
                            radius: 7
                            color: cur ? Theme.accentSoftOn(QsWindow.window?.screen?.name ?? "") : phoneMouse.containsMouse ? Theme.surfaceHi : "transparent"
                            border.width: cur ? 1 : 0
                            border.color: Theme.accentLineOn(QsWindow.window?.screen?.name ?? "")
                            Text {
                                id: phoneIcon
                                anchors.left: parent.left
                                anchors.leftMargin: 8
                                anchors.verticalCenter: parent.verticalCenter
                                width: 18
                                horizontalAlignment: Text.AlignHCenter
                                text: "󰄜"
                                color: phoneItem.cur ? Theme.accentOn(QsWindow.window?.screen?.name ?? "") : Theme.fgDim
                                font.family: Theme.iconFont
                                font.pixelSize: 14
                            }
                            Text {
                                anchors.left: phoneIcon.right
                                anchors.leftMargin: 8
                                anchors.right: phoneBusy.left
                                anchors.rightMargin: 6
                                anchors.verticalCenter: parent.verticalCenter
                                text: Phone.phone?.name ?? I18n.t("MY_PHONE")
                                elide: Text.ElideRight
                                color: Theme.fg
                                font.family: Theme.font
                                font.pixelSize: Theme.fontSize - 1
                                font.weight: phoneItem.cur ? Font.DemiBold : Font.Normal
                            }
                            Text {
                                id: phoneBusy
                                anchors.right: parent.right
                                anchors.rightMargin: 8
                                anchors.verticalCenter: parent.verticalCenter
                                // The first list takes a while on a full phone.
                                text: !win.phoneOpening ? "" : phoneItem.loading && win.storage.total > 0
                                    ? Math.min(99, Math.floor(100 * win.storage.done / win.storage.total)) + " %" : "…"
                                color: Theme.fgDim
                                font.family: Theme.font
                                font.pixelSize: Theme.fontSize - 3
                            }
                            MouseArea {
                                id: phoneMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: win.openPhone(win.activePane, "")
                            }
                        }
                        ToolButton {
                            width: sideCol.width
                            icon: "󰖟"
                            label: I18n.t("SHARES_NET_BTN")
                            onClicked: win.openShareDialog()
                        }
                        Repeater {
                            model: win.mounts
                            delegate: Rectangle {
                                id: mountItem
                                required property var modelData
                                width: sideCol.width
                                height: 32
                                radius: 7
                                color: mountMouse.containsMouse ? Theme.surfaceHi : "transparent"
                                Row {
                                    anchors.left: parent.left
                                    anchors.leftMargin: 8
                                    anchors.right: parent.right
                                    anchors.rightMargin: 4
                                    anchors.verticalCenter: parent.verticalCenter
                                    spacing: 6
                                    Text { anchors.verticalCenter: parent.verticalCenter; text: "󰖟"; color: Theme.accent2On(QsWindow.window?.screen?.name ?? ""); font.family: Theme.iconFont; font.pixelSize: 14 }
                                    Text {
                                        anchors.verticalCenter: parent.verticalCenter
                                        width: parent.width - 18 - 6 - unmountBtn.width - 10
                                        text: modelData.label
                                        elide: Text.ElideRight
                                        color: Theme.fg
                                        font.family: Theme.font
                                        font.pixelSize: Theme.fontSize - 1
                                    }
                                    MouseArea {
                                        id: unmountBtn
                                        anchors.verticalCenter: parent.verticalCenter
                                        width: 22; height: 22
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        opacity: mountMouse.containsMouse ? 1 : 0
                                        Text { anchors.centerIn: parent; text: "󰗽"; color: Theme.fgDim; font.family: Theme.iconFont; font.pixelSize: 13 }
                                        onClicked: win.unmount(modelData.uri)
                                    }
                                }
                                MouseArea {
                                    id: mountMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: if (win.activePane) win.activePane.navigate(modelData.uri, true)
                                }
                            }
                        }
                    }
                }
            }

            // Panneaux
            Row {
                id: panesRow
                anchors.left: sidebar.right
                anchors.leftMargin: 8
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                anchors.right: peek.left
                anchors.rightMargin: peek.on ? 8 : 0
                spacing: 8

                FilePane {
                    id: paneA
                    manager: win
                    overlay: overlayLayer
                    side: "left"
                    width: win.isSplit ? (panesRow.width - panesRow.spacing) / 2 : panesRow.width
                    height: panesRow.height
                    active: true
                }
                FilePane {
                    id: paneB
                    manager: win
                    overlay: overlayLayer
                    side: "right"
                    visible: win.isSplit
                    width: win.isSplit ? (panesRow.width - panesRow.spacing) / 2 : 0
                    height: panesRow.height
                    active: false
                }
            }

            FilePeek {
                id: peek
                on: Settings.data.filesPeek && win.open
                visible: on
                // The list keeps some room, whatever was chosen in a larger window
                readonly property real most: Math.max(220, content.width - sidebar.width - (win.isSplit ? 740 : 380))
                function fit(w: real): int { return Math.round(Math.max(220, Math.min(most, w))); }
                width: on ? fit(edge.pressed ? edge.wanted : Settings.data.filesPeekWidth) : 0
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                anchors.right: parent.right
                entry: {
                    const p = win.activePane, sel = p.selectedUris;
                    return sel.length === 1 ? p.entries.find(e => e.uri === sel[0]) ?? null : null;
                }
                onOpenAsked: e => win.openEntry(e, win.activePane)
                onExtractAsked: e => win.extract(e, "")
                onCloseAsked: Settings.data.filesPeek = false
            }
            // Its edge: dragged for the width, double click for the usual one
            MouseArea {
                id: edge
                property real wanted: 0
                property real grip: 0
                visible: peek.on
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                x: peek.x - 8 - (width - 8) / 2
                width: Theme.touch ? 24 : 12
                hoverEnabled: true
                preventStealing: true
                cursorShape: Qt.SplitHCursor
                onPressed: mouse => { grip = mouse.x + x - peek.x; wanted = peek.width; }
                onPositionChanged: mouse => { if (pressed) wanted = content.width - (mouse.x + x - grip); }
                onReleased: Settings.data.filesPeekWidth = peek.fit(wanted)
                onDoubleClicked: { wanted = 360; Settings.data.filesPeekWidth = 360; }
                Rectangle {
                    anchors.centerIn: parent
                    width: 4
                    height: edge.pressed ? 72 : 48
                    radius: 2
                    color: edge.pressed || edge.containsMouse ? Theme.accentOn(QsWindow.window?.screen?.name ?? "") : Theme.borderHi
                    Behavior on height { NumberAnimation { duration: Animations.fast } }
                }
            }
        }

        // ---- Barre d'état générale
        Item {
            id: statusRoot
            anchors.bottom: parent.bottom
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.leftMargin: 18
            anchors.rightMargin: 18
            height: 26
            Text {
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                text: win.toast
                visible: win.toast !== ""
                color: win.toastBad ? Theme.bad : Theme.good
                font.family: Theme.font
                font.pixelSize: Theme.fontSize - 2
                elide: Text.ElideRight
                width: parent.width - clipLabel.width - 16
            }
            Text {
                id: clipLabel
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                text: ShellState.fileClip.length > 0 ? (ShellState.fileClipMode === "cut" ? I18n.t("CLIPBOARD_X_TO_MOVE", [ShellState.fileClip.length]) : I18n.t("CLIPBOARD_X_TO_COPY", [ShellState.fileClip.length])) : ""
                color: Theme.fgDim
                font.family: Theme.font
                font.pixelSize: Theme.fontSize - 3
            }
        }

        // ---- Couche des menus/dialogues
        Item {
            id: overlayLayer
            anchors.fill: parent
            z: 50

            // Choix de l'affichage
            Item {
                visible: win.viewMenuOpen
                anchors.fill: parent
                MouseArea { anchors.fill: parent; acceptedButtons: Qt.LeftButton; onClicked: win.viewMenuOpen = false }
                Rectangle {
                    width: 250
                    height: viewMenuCol.implicitHeight + 16
                    x: Math.max(10, Math.min(overlayLayer.width - width - 10, win.viewMenuX))
                    y: Math.max(10, Math.min(overlayLayer.height - height - 10, win.viewMenuY))
                    radius: 10
                    color: Theme.oled ? "#16161c" : "#22232e"
                    border.width: 1
                    border.color: Theme.borderHi
                    Column {
                        id: viewMenuCol
                        x: 8; y: 8
                        width: parent.width - 16
                        spacing: 2
                        Repeater {
                            model: [
                                { key: "details", icon: "󰈛", label: "VIEW_DETAILS" },
                                { key: "small", icon: "󰕚", label: "VIEW_SMALL" },
                                { key: "large", icon: "󰕛", label: "VIEW_LARGE" }
                            ]
                            delegate: Rectangle {
                                id: viewRow
                                required property var modelData
                                readonly property bool on: Settings.data.filesView === modelData.key
                                width: viewMenuCol.width
                                height: 34
                                radius: 7
                                color: viewMouse.containsMouse ? Theme.surfaceHi : (on ? Theme.accentSoftOn(QsWindow.window?.screen?.name ?? "") : "transparent")
                                Row {
                                    anchors.left: parent.left
                                    anchors.right: parent.right
                                    anchors.leftMargin: 8
                                    anchors.rightMargin: 8
                                    anchors.verticalCenter: parent.verticalCenter
                                    spacing: 8
                                    Text {
                                        anchors.verticalCenter: parent.verticalCenter
                                        width: 18
                                        horizontalAlignment: Text.AlignHCenter
                                        text: viewRow.modelData.icon
                                        color: viewRow.on ? Theme.accentOn(QsWindow.window?.screen?.name ?? "") : Theme.fgDim
                                        font.family: Theme.iconFont
                                        font.pixelSize: 15
                                    }
                                    Text {
                                        anchors.verticalCenter: parent.verticalCenter
                                        width: parent.width - 18 - 16 - 18
                                        text: I18n.t(viewRow.modelData.label)
                                        elide: Text.ElideRight
                                        color: Theme.fg
                                        font.family: Theme.font
                                        font.pixelSize: Theme.fontSize - 1
                                        font.weight: viewRow.on ? Font.DemiBold : Font.Normal
                                    }
                                    Text {
                                        anchors.verticalCenter: parent.verticalCenter
                                        width: 18
                                        horizontalAlignment: Text.AlignHCenter
                                        visible: viewRow.on
                                        text: "󰄬"
                                        color: Theme.accentOn(QsWindow.window?.screen?.name ?? "")
                                        font.family: Theme.iconFont
                                        font.pixelSize: 14
                                    }
                                }
                                MouseArea {
                                    id: viewMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: win.setView(viewRow.modelData.key)
                                }
                            }
                        }
                    }
                }
            }

            // Choix des colonnes de la liste détaillée
            Item {
                visible: win.columnsOpen
                anchors.fill: parent
                MouseArea { anchors.fill: parent; acceptedButtons: Qt.LeftButton; onClicked: win.columnsOpen = false }
                Rectangle {
                    width: 460
                    height: colPicker.implicitHeight + 20
                    x: Math.max(10, Math.min(overlayLayer.width - width - 10, win.columnsX))
                    y: Math.max(10, Math.min(overlayLayer.height - height - 10, win.columnsY))
                    radius: 10
                    color: Theme.oled ? "#16161c" : "#22232e"
                    border.width: 1
                    border.color: Theme.borderHi
                    Column {
                        id: colPicker
                        x: 12; y: 10
                        width: parent.width - 24
                        spacing: 6
                        Text {
                            text: I18n.t("COLUMNS")
                            color: Theme.fgDim
                            font.family: Theme.font
                            font.pixelSize: Theme.fontSize - 3
                            font.weight: Font.DemiBold
                        }
                        Grid {
                            id: colGrid
                            width: parent.width
                            columns: 2
                            columnSpacing: 8
                            rowSpacing: 2
                            Repeater {
                                model: win.fileColumnDefs
                                delegate: Rectangle {
                                    id: colRow
                                    required property var modelData
                                    readonly property bool on: win.columnEnabled(modelData.key)
                                    width: (colGrid.width - colGrid.columnSpacing) / 2
                                    height: 30
                                    radius: 7
                                    color: colMouse.containsMouse ? Theme.surfaceHi : "transparent"
                                    Row {
                                        anchors.left: parent.left
                                        anchors.right: parent.right
                                        anchors.leftMargin: 6
                                        anchors.rightMargin: 6
                                        anchors.verticalCenter: parent.verticalCenter
                                        spacing: 7
                                        Rectangle {
                                            anchors.verticalCenter: parent.verticalCenter
                                            width: 17; height: 17; radius: 4
                                            color: colRow.on ? Theme.accentOn(QsWindow.window?.screen?.name ?? "") : "transparent"
                                            border.width: 1
                                            border.color: colRow.on ? "transparent" : Theme.borderHi
                                            Text {
                                                anchors.centerIn: parent
                                                visible: colRow.on
                                                text: "󰄬"
                                                color: Theme.accentInk
                                                font.family: Theme.iconFont
                                                font.pixelSize: 11
                                            }
                                        }
                                        Text {
                                            anchors.verticalCenter: parent.verticalCenter
                                            width: parent.width - 17 - 7
                                            text: I18n.t(colRow.modelData.label)
                                            elide: Text.ElideRight
                                            color: Theme.fg
                                            font.family: Theme.font
                                            font.pixelSize: Theme.fontSize - 2
                                        }
                                    }
                                    MouseArea {
                                        id: colMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: win.toggleColumn(colRow.modelData.key)
                                    }
                                }
                            }
                        }
                    }
                }
            }

            // Menu contextuel
            Item {
                visible: win.contextMenu !== null
                anchors.fill: parent
                MouseArea { anchors.fill: parent; acceptedButtons: Qt.LeftButton; onClicked: win.contextMenu = null }
                Rectangle {
                    visible: win.contextMenu !== null
                    x: win.contextMenu ? win.contextMenu.x : 0
                    y: Math.max(8, Math.min(win.contextMenu ? win.contextMenu.y : 0, overlayLayer.height - height - 8))
                    width: 210
                    height: (win.contextMenu?.drop ? dropCol : menuCol).implicitHeight + 12
                    radius: 10
                    color: Theme.oled ? "#16161c" : "#22232e"
                    border.width: 1
                    border.color: Theme.borderHi
                    Column {
                        id: menuCol
                        visible: !win.contextMenu?.drop
                        readonly property bool trash: (win.contextMenu?.pane?.uri ?? "").startsWith("trash:")
                        x: 6; y: 6
                        width: parent.width - 12
                        spacing: 1
                        component MenuItem: Rectangle {
                            id: mi
                            property string icon: ""
                            property string label: ""
                            property bool danger: false
                            property bool enabled: true
                            width: menuCol.width
                            height: 30
                            radius: 6
                            color: miMouse.containsMouse && enabled ? Theme.surfaceHi : "transparent"
                            opacity: enabled ? 1 : 0.35
                            Row {
                                anchors.left: parent.left; anchors.leftMargin: 8; anchors.verticalCenter: parent.verticalCenter; spacing: 8
                                Text { anchors.verticalCenter: parent.verticalCenter; text: mi.icon; color: mi.danger ? Theme.bad : Theme.fg; font.family: Theme.iconFont; font.pixelSize: 13 }
                                Text { anchors.verticalCenter: parent.verticalCenter; text: mi.label; color: mi.danger ? Theme.bad : Theme.fg; font.family: Theme.font; font.pixelSize: Theme.fontSize - 2 }
                            }
                            MouseArea {
                                id: miMouse
                                anchors.fill: parent
                                enabled: mi.enabled
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    const e = win.contextMenu ? win.contextMenu.entry : null;
                                    win.contextMenu = null;
                                    if (e) mi.activated(e);
                                }
                            }
                            signal activated(var entry)
                        }
                        MenuItem { icon: "󰈑"; label: I18n.t("OPEN_BTN"); onActivated: e => win.openEntry(e, win.activePane) }
                        MenuItem { icon: "󰛫"; label: I18n.t("EXTRACT_HERE"); visible: FileInfo.isArchive(win.contextMenu?.entry) && !menuCol.trash; onActivated: e => win.extract(e, "") }
                        MenuItem { icon: "󰗄"; label: I18n.t("COMPRESS"); visible: !menuCol.trash; onActivated: e => win.promptCompress() }
                        MenuItem { icon: "󰆏"; label: I18n.t("COPY"); onActivated: e => { win.actionCopy(false); } }
                        MenuItem { icon: "󰆐"; label: I18n.t("CUT"); onActivated: e => { win.actionCopy(true); } }
                        MenuItem { icon: "󰆒"; label: I18n.t("PASTE"); enabled: ShellState.fileClip.length > 0; onActivated: e => { win.actionPaste(); } }
                        Rectangle { width: menuCol.width; height: 1; color: Theme.border }
                        MenuItem { icon: "󰁔"; label: I18n.t("COPY_TO_OTHER_PANE"); enabled: win.isSplit; onActivated: e => { win.actionTransfer(false); } }
                        MenuItem { icon: "󰑮"; label: I18n.t("MOVE_TO_OTHER_PANE"); enabled: win.isSplit; onActivated: e => { win.actionTransfer(true); } }
                        Rectangle { width: menuCol.width; height: 1; color: Theme.border }
                        MenuItem { icon: "󰏫"; label: I18n.t("RENAME"); onActivated: e => { win.promptRename(); } }
                        MenuItem { icon: "󰩹"; label: I18n.t("DELETE"); danger: true; onActivated: e => { win.actionDelete(); } }
                        MenuItem { icon: "󰩹"; label: I18n.t("EMPTY_TRASH"); visible: menuCol.trash; danger: true; onActivated: e => { win.actionEmptyTrash(); } }
                        Rectangle { width: menuCol.width; height: 1; color: Theme.border }
                        MenuItem { icon: "󰉋"; label: I18n.t("FOLDER_NEW"); onActivated: e => win.promptNewFolder() }
                        MenuItem { icon: "󰈔"; label: I18n.t("FILE_NEW"); onActivated: e => win.promptNewFile() }
                        MenuItem { icon: "󰑓"; label: I18n.t("REFRESH"); onActivated: e => win.actionRefresh() }
                    }
                    Column {
                        id: dropCol
                        x: 6; y: 6
                        width: parent.width - 12
                        spacing: 4
                        visible: !!win.contextMenu?.drop
                        ToolButton { width: parent.width; icon: "󰆏"; label: I18n.t("COPY_HERE"); onClicked: win.dropDone(false) }
                        ToolButton { width: parent.width; icon: "󰑮"; label: I18n.t("MOVE_HERE"); onClicked: win.dropDone(true) }
                    }
                }
            }

            // Dialogue nouveau dossier / fichier / renommer
            Rectangle {
                visible: win.dialog !== null
                anchors.fill: parent
                color: Qt.rgba(0, 0, 0, 0.45)
                MouseArea { anchors.fill: parent }
                Glass {
                    anchors.centerIn: parent
                    width: Math.min(parent.width - 60, 460)
                    height: dialogCol.implicitHeight + 36
                    strong: true
                    radius: Theme.radius + 4
                    Column {
                        id: dialogCol
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.top: parent.top
                        anchors.margins: 18
                        spacing: 12
                        Text {
                            text: win.dialog ? win.dialog.title : ""
                            color: Theme.fg
                            font.family: Theme.font
                            font.pixelSize: Theme.fontSize + 2
                            font.weight: Font.DemiBold
                        }
                        CcField {
                            id: dialogField
                            width: parent.width
                            visible: win.dialog?.mode !== "unlock"
                            placeholder: I18n.t("NAME")
                            onAccepted: win.submitDialog()
                        }
                        Row {
                            spacing: 6
                            visible: win.dialog?.mode === "compress"
                            Repeater {
                                model: [".zip", ".7z", ".tar.gz"]
                                CcButton {
                                    required property string modelData
                                    text: modelData
                                    primary: win.archiveKind === modelData
                                    onClicked: win.archiveKind = modelData
                                }
                            }
                        }
                        CcField {
                            id: dialogPwd
                            width: parent.width
                            visible: win.dialog?.mode === "unlock" || win.dialog?.mode === "compress" && win.archiveKind !== ".tar.gz"
                            password: true
                            revealable: true
                            placeholder: I18n.t(win.dialog?.mode === "unlock" ? "PWD" : "ARCHIVE_PWD_HINT")
                            onAccepted: win.submitDialog()
                        }
                        Row {
                            anchors.right: parent.right
                            spacing: 8
                            CcButton { text: I18n.t("CANCEL"); onClicked: win.dialog = null }
                            CcButton { text: I18n.t("CONFIRM"); primary: true; onClicked: win.submitDialog() }
                        }
                    }
                }
            }

            // Confirmation suppression définitive
            Rectangle {
                visible: win.confirmReq !== null
                anchors.fill: parent
                color: Qt.rgba(0, 0, 0, 0.45)
                MouseArea { anchors.fill: parent }
                Glass {
                    anchors.centerIn: parent
                    width: Math.min(parent.width - 60, 440)
                    height: confirmCol.implicitHeight + 36
                    strong: true
                    radius: Theme.radius + 4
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
                            CcButton { text: win.confirmReq ? win.confirmReq.button : I18n.t("DELETE"); danger: !win.confirmReq?.safe; primary: !!win.confirmReq?.safe; onClicked: { const a = win.confirmReq ? win.confirmReq.action : null; win.confirmReq = null; if (a) a(); } }
                        }
                    }
                }
            }

            // Dialogue partage réseau
            Rectangle {
                visible: win.shareOpen
                anchors.fill: parent
                color: Qt.rgba(0, 0, 0, 0.45)
                MouseArea { anchors.fill: parent }
                Glass {
                    anchors.centerIn: parent
                    width: Math.min(parent.width - 60, 560)
                    height: shareCol.implicitHeight + 36
                    strong: true
                    radius: Theme.radius + 4
                    Column {
                        id: shareCol
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.top: parent.top
                        anchors.margins: 18
                        spacing: 10
                        Text { text: I18n.t("SHARE_MOUNT"); color: Theme.fg; font.family: Theme.font; font.pixelSize: Theme.fontSize + 2; font.weight: Font.DemiBold }
                        Row {
                            spacing: 6
                            Repeater {
                                model: ["smb", "nfs", "sftp", "ftp", "dav", "davs"]
                                delegate: MouseArea {
                                    required property string modelData
                                    width: 62; height: 30
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: win.setShare("scheme", modelData)
                                    Rectangle {
                                        anchors.fill: parent
                                        radius: 8
                                        color: win.shareForm.scheme === modelData ? Theme.accentOn(QsWindow.window?.screen?.name ?? "") : Theme.surface
                                        border.width: 1
                                        border.color: win.shareForm.scheme === modelData ? "transparent" : Theme.border
                                        Text { anchors.centerIn: parent; text: modelData.toUpperCase(); color: win.shareForm.scheme === modelData ? Theme.accentInk : Theme.fg; font.family: Theme.font; font.pixelSize: Theme.fontSize - 2; font.weight: Font.DemiBold }
                                    }
                                }
                            }
                        }
                        Row {
                            width: parent.width
                            spacing: 8
                            CcField { id: shareHost; width: parent.width * 0.52; placeholder: I18n.t("SERVER_PLACEHOLDER"); text: win.shareForm.host; onTextChanged: if (win.shareForm.host !== text) win.setShare("host", text) }
                            CcField { width: parent.width * 0.48 - 8; placeholder: I18n.t("SHARE_PATH_PLACEHOLDER"); text: win.shareForm.path; onTextChanged: if (win.shareForm.path !== text) win.setShare("path", text) }
                        }
                        Row {
                            width: parent.width
                            spacing: 8
                            CcField { width: parent.width * 0.31; placeholder: I18n.t("USER_NAME"); text: win.shareForm.user; onTextChanged: if (win.shareForm.user !== text) win.setShare("user", text) }
                            CcField { id: sharePwd; width: parent.width * 0.38; placeholder: I18n.t("PWD"); password: true; revealable: true; text: win.shareForm.password; onTextChanged: if (win.shareForm.password !== text) win.setShare("password", text) }
                            CcField { width: parent.width * 0.31 - 16; placeholder: I18n.t("DOMAIN"); text: win.shareForm.domain; onTextChanged: if (win.shareForm.domain !== text) win.setShare("domain", text) }
                        }
                        Row {
                            width: parent.width
                            spacing: 8
                            Toggle { anchors.verticalCenter: parent.verticalCenter; checked: win.shareForm.anonymous; onToggled: win.setShare("anonymous", !win.shareForm.anonymous) }
                            Text { anchors.verticalCenter: parent.verticalCenter; text: I18n.t("ANONYMOUS_LOGIN"); color: Theme.fg; font.family: Theme.font; font.pixelSize: Theme.fontSize - 1 }
                            Text { anchors.verticalCenter: parent.verticalCenter; text: win.schemeUri(); color: Theme.fgDim; font.family: Theme.iconFont; font.pixelSize: Theme.fontSize - 3; elide: Text.ElideMiddle; width: Math.min(implicitWidth, parent.width * 0.5) }
                        }
                        Text {
                            width: parent.width
                            visible: win.shareBusy || win.shareError !== ""
                            text: win.shareBusy ? I18n.t("CONNECTING") : win.shareError
                            color: !win.shareBusy && win.shareError !== "" ? Theme.bad : Theme.fgDim
                            font.family: Theme.font
                            font.pixelSize: Theme.fontSize - 2
                            wrapMode: Text.WordWrap
                        }
                        Row {
                            anchors.right: parent.right
                            spacing: 8
                            CcButton { text: I18n.t("CANCEL"); enabled: !win.shareBusy; onClicked: win.shareOpen = false }
                            CcButton { text: I18n.t("MOUNT"); primary: true; busy: win.shareBusy; enabled: !win.shareBusy; onClicked: win.submitMount() }
                        }
                    }
                }
            }
        }
    }

    // ---- Processus auxiliaires ------------------------------------------------
    Process {
        id: placesCmd
        function run(args) {
            if (running) running = false;
            command = args;
            running = true;
        }
        stdout: StdioCollector {
            onStreamFinished: {
                let res = {};
                try { res = JSON.parse(text.trim()); } catch (e) { return; }
                if (!res.ok) return;
                win.places = res.places || [];
                win.mounts = res.mounts || [];
                if (win.tabs.length === 0 && win.open) {
                    const home = win.places.find(p => p.id === "home");
                    win.newTab(home ? home.uri : win.homeUri);
                }
            }
        }
    }
}
