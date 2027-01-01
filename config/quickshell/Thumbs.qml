pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Preview pictures of files that Qt cannot show by itself (videos, some image formats).
// bin/qs-peek makes them; they are asked for one at a time and kept for the session.
Singleton {
    id: root

    property var paths: ({})          // key -> picture URL, empty when there is no preview
    property var queue: []            // [{ key, uri }]
    property string current: ""
    readonly property string helper: Quickshell.env("HOME") + "/.local/bin/qs-peek"

    function keyFor(e): string {
        return e ? (e.target || e.uri) + "|" + (e.mtime ?? 0) + "|" + (e.size ?? 0) : "";
    }
    function urlFor(e): string { return e ? (paths[keyFor(e)] ?? "") : ""; }
    function ask(e): void {
        if (!e) return;
        const key = keyFor(e);
        if (key === "" || Object.prototype.hasOwnProperty.call(paths, key)) return;
        for (const q of queue) if (q.key === key) return;
        if (current === key) return;
        queue = queue.concat([{ key: key, uri: e.target || e.uri }]);
        pump();
    }
    function pump(): void {
        if (proc.running || queue.length === 0) return;
        const req = queue[0];
        queue = queue.slice(1);
        current = req.key;
        proc.command = [helper, req.uri, "1"];
        proc.running = true;
    }

    Process {
        id: proc
        stdout: StdioCollector {
            onStreamFinished: {
                let url = "";
                try {
                    const r = JSON.parse(text.trim());
                    if (r && r.ok && r.kind === "image" && r.image)
                        url = "file://" + r.image.split("/").map(encodeURIComponent).join("/");
                } catch (e) {}
                const next = Object.assign({}, root.paths);
                next[root.current] = url;
                root.paths = next;
                finish.restart();
            }
        }
        stderr: SplitParser { onRead: line => console.warn("thumbs:", line) }
    }
    Timer {
        id: finish
        interval: 20
        onTriggered: { root.current = ""; root.pump(); }
    }
}
