pragma Singleton
import QtQuick
import Quickshell

// Groups applications by their freedesktop main categories for the launcher category picker.
Singleton {
    id: root

    readonly property var defs: [
        { id: "internet",  icon: "󰖟", label: "CAT_INTERNET",    match: ["Network", "WebBrowser", "Email", "Chat", "InstantMessaging", "FileTransfer", "P2P", "RemoteAccess", "Telephony"] },
        { id: "media",     icon: "󰝚", label: "CAT_MEDIA",       match: ["AudioVideo", "Audio", "Video", "Player", "Music", "Recorder", "TV", "DiscBurning", "AudioVideoEditing"] },
        { id: "graphics",  icon: "󰋩", label: "CAT_GRAPHICS",    match: ["Graphics", "Photography", "2DGraphics", "VectorGraphics", "RasterGraphics", "3DGraphics", "Scanning", "Viewer"] },
        { id: "office",    icon: "󰈙", label: "CAT_OFFICE",      match: ["Office", "Spreadsheet", "WordProcessor", "Presentation", "Calendar", "ContactManagement", "Database", "Finance", "Publishing"] },
        { id: "games",     icon: "󰊴", label: "GAMES",           match: ["Game", "ActionGame", "AdventureGame", "Simulation", "StrategyGame", "SportsGame"] },
        { id: "dev",       icon: "󰅩", label: "CAT_DEVELOPMENT", match: ["Development", "IDE", "Building", "Debugger", "Profiling", "RevisionControl", "Translation", "WebDevelopment"] },
        { id: "education", icon: "󰑴", label: "CAT_EDUCATION",   match: ["Education", "Science", "Math", "Languages", "Art", "History"] },
        { id: "system",    icon: "󰒓", label: "CAT_SYSTEM",      match: ["Settings", "System", "Administration", "Security", "Monitor", "FileManager", "PackageManager", "TerminalEmulator"] },
        { id: "utility",   icon: "󰓫", label: "CAT_UTILITY",     match: ["Utility", "TextEditor", "Archiving", "Compression", "FileTools", "Calculator", "Clock", "Document", "Core"] }
    ]
    readonly property var other: ({ id: "other", icon: "󰏗", label: "CAT_OTHER" })

    function idOf(entry: var): string {
        const cats = entry.categories ?? [];
        for (const d of defs)
            if (cats.some(c => d.match.includes(c))) return d.id;
        return "other";
    }
    // Only the categories that have at least one application.
    function available(apps: var): var {
        const counts = {};
        for (const e of apps) {
            const id = idOf(e);
            counts[id] = (counts[id] ?? 0) + 1;
        }
        const out = defs.filter(d => counts[d.id] > 0);
        if (counts.other > 0) out.push(other);
        return out;
    }
    function appsIn(apps: var, id: string): var {
        return id === "all" ? apps : apps.filter(e => idOf(e) === id);
    }
    function labelOf(id: string): string {
        if (id === "all") return I18n.t("LAUNCH_CAT_ALL");
        return I18n.t((defs.find(d => d.id === id) ?? other).label);
    }
    function iconOf(id: string): string {
        if (id === "all") return "󰀻";
        return (defs.find(d => d.id === id) ?? other).icon;
    }
}
