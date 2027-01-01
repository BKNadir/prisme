pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Previews and thumbnails: bin/qs-peek answers are kept in memory for the session
// (a small LRU) and on disk (~/.cache/prisme/peek), requested one at a time.
Singleton {
    id: root

    readonly property string helper: Quickshell.env("HOME") + "/.local/bin/qs-peek"
    property var results: ({})       // key -> answer of qs-peek
    property var order: []           // keys, least recently used first
    property var queue: []           // [{ key, uri, page }]
    property string current: ""
    readonly property int maxResults: 200

    function keyFor(entry, page): string {
        if (!entry) return "";
        const uri = entry.target || entry.uri || "";
        if (uri === "") return "";
        return uri + "|" + (entry.mtime ?? 0) + "|" + (entry.size ?? 0) + "|" + (page ?? 1);
    }
    function resultFor(entry, page): var {
        const key = keyFor(entry, page);
        return key === "" ? null : (results[key] ?? null);
    }
    function fileUrl(path): string {
        return path ? "file://" + path.split("/").map(encodeURIComponent).join("/") : "";
    }
    function touch(key): void {
        order = order.filter(k => k !== key).concat([key]);
    }
    function store(key, res): void {
        const next = Object.assign({}, results);
        next[key] = res;
        let ord = order.filter(k => k !== key);
        ord.push(key);
        while (ord.length > maxResults) {
            const old = ord.shift();
            if (old !== key) delete next[old];
        }
        order = ord;
        results = next;
    }
    function ask(entry, page): void {
        const key = keyFor(entry, page);
        if (key === "") return;
        if (Object.prototype.hasOwnProperty.call(results, key)) { touch(key); return; }
        if (current === key) return;
        for (const q of queue) if (q.key === key) return;
        queue = queue.concat([{ key: key, uri: entry.target || entry.uri, page: page ?? 1 }]);
        pump();
    }
    function pump(): void {
        if (proc.running || queue.length === 0) return;
        const req = queue[0];
        queue = queue.slice(1);
        current = req.key;
        proc.command = [helper, req.uri, String(req.page)];
        proc.running = true;
    }

    Process {
        id: proc
        stdout: StdioCollector {
            onStreamFinished: {
                let r = null;
                try { r = JSON.parse(text.trim()); } catch (e) {}
                if (!r || typeof r !== "object") r = { ok: false, kind: "none", facts: [] };
                root.store(root.current, r);
                finish.restart();
            }
        }
        stderr: SplitParser { onRead: line => console.warn("preview:", line) }
    }
    Timer {
        id: finish
        interval: 20
        onTriggered: { root.current = ""; root.pump(); }
    }
}
