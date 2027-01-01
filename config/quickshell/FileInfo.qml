pragma Singleton
import QtQuick
import Quickshell

// How a file is shown (icon, colour, size, date), for the file manager and the file picker.
Singleton {
    function humanSize(b: real): string {
        if (!b || b < 0) return "—";
        const u = ["UNIT_B", "UNIT_KB", "UNIT_MB", "UNIT_GB", "UNIT_TB"];
        let i = 0, n = b;
        while (n >= 1024 && i < u.length - 1) { n /= 1024; i++; }
        return (i === 0 ? Math.round(n) : n.toFixed(1)) + " " + I18n.t(u[i]);
    }
    function formatDate(ts: real): string {
        if (!ts) return "—";
        const d = new Date(ts * 1000);
        const p = n => (n < 10 ? "0" : "") + n;
        return p(d.getDate()) + "/" + p(d.getMonth() + 1) + "/" + d.getFullYear() + " " + p(d.getHours()) + ":" + p(d.getMinutes());
    }
    // What bin/qs-archive unpacks
    function isArchive(e): bool {
        return !!e && !e.isDir && /\.(zip|7z|rar|tar|tgz|tbz2?|txz|tzst|gz|bz2|xz|zst|iso|cab|jar|deb|rpm|cbz|cbr|(7z|zip)\.001)$/i.test(e.name ?? "");
    }
    function iconFor(e): string {
        if (!e) return "󰈔";
        if (e.isSymlink) return "󰌷";
        if (e.isDir) return "󰉋";
        const m = e.mime ?? "", n = (e.name ?? "").toLowerCase();
        if (m.startsWith("image/")) return "󰋩";
        if (m.startsWith("video/")) return "󰕧";
        if (m.startsWith("audio/")) return "󰝚";
        if (m === "application/pdf") return "󰈦";
        if (isArchive(e)) return "󰗄";
        if (/\.(sh|bash|zsh|run|exe|appimage)$/.test(n)) return "󰆍";
        if (/\.(lua|js|ts|py|rs|c|cpp|h|hpp|java|kt|go|json|xml|yaml|yml|toml|conf|ini|css|html|qml)$/.test(n)) return "󰅩";
        if (m.startsWith("text/")) return "󰈙";
        return "󰈔";
    }
    function extensionFor(e): string {
        if (!e) return "";
        if (e.extension !== undefined) return e.extension;
        const n = e.name ?? "", i = n.lastIndexOf(".");
        return i > 0 && i < n.length - 1 ? n.slice(i + 1) : "";
    }
    function targetFor(e): string {
        const u = e?.linkTarget ?? "";
        if (!u.startsWith("file://")) return u;
        try { return decodeURIComponent(u.slice(7)); } catch (err) { return u; }
    }
    // Kind of file, as shown in the detailed list.
    function typeFor(e): string {
        if (!e) return "";
        if (e.isDir) return I18n.t("TYPE_FOLDER");
        const m = e.mime ?? "", n = (e.name ?? "").toLowerCase();
        if (m.startsWith("image/")) return I18n.t("TYPE_IMAGE");
        if (m.startsWith("video/")) return I18n.t("TYPE_VIDEO");
        if (m.startsWith("audio/")) return I18n.t("TYPE_AUDIO");
        if (m === "application/pdf") return I18n.t("TYPE_PDF");
        if (isArchive(e)) return I18n.t("TYPE_ARCHIVE");
        if (/\.(sh|bash|zsh|run|exe|appimage)$/.test(n)) return I18n.t("TYPE_SCRIPT");
        if (/\.(lua|js|ts|py|rs|c|cpp|h|hpp|java|kt|go|json|xml|yaml|yml|toml|conf|ini|css|html|qml)$/.test(n)) return I18n.t("TYPE_CODE");
        if (m.startsWith("text/")) return I18n.t("TYPE_TEXT");
        return I18n.t("FILE");
    }
    function colorFor(e): color {
        if (!e) return Theme.fgDim;
        if (e.isDir) return Theme.accentOn(QsWindow.window?.screen?.name ?? "");
        if (e.isSymlink) return Theme.accent2On(QsWindow.window?.screen?.name ?? "");
        const m = e.mime ?? "", n = (e.name ?? "").toLowerCase();
        if (m.startsWith("image/")) return "#7fdcf0";
        if (m.startsWith("video/")) return "#c4a7ff";
        if (m.startsWith("audio/")) return Theme.good;
        if (m === "application/pdf") return Theme.bad;
        if (isArchive(e)) return Theme.warn;
        if (/\.(sh|bash|zsh|run|exe|appimage)$/.test(n)) return Theme.good;
        if (/\.(lua|js|ts|py|rs|c|cpp|h|hpp|java|kt|go|json|xml|yaml|yml|toml|conf|ini|css|html|qml)$/.test(n)) return Theme.warn;
        return Theme.fgDim;
    }
}
