import QtQuick
import Quickshell

// Control center: default applications and applications launched at startup.
Column {
    id: root
    width: parent ? parent.width : 800
    spacing: 16
    readonly property real w: Math.min(width, 760)
    readonly property string bin: Quickshell.env("HOME") + "/.local/bin/"

    property var defaults: ({})
    property var startup: ({ entries: [], apps: [] })      // see qs-defaults startup

    readonly property var categories: [
        { id: "web", icon: "󰖟", label: "APP_WEB" },
        { id: "mail", icon: "󰇮", label: "APP_MAIL" },
        { id: "files", icon: "󰉋", label: "APP_FOLDERS" },
        { id: "music", icon: "󰝚", label: "MUSIC" },
        { id: "video", icon: "󰕧", label: "VIDEOS" },
        { id: "images", icon: "󰋩", label: "PICTURES" },
        { id: "pdf", icon: "󰈦", label: "APP_PDF" },
        { id: "text", icon: "󰈙", label: "APP_TEXT" },
        { id: "archive", icon: "󰗄", label: "APP_ARCHIVES" }
    ]

    function refresh(): void {
        defs.run([bin + "qs-defaults", "list"]);
        auto.run([bin + "qs-defaults", "startup"]);
    }
    readonly property var animKinds: ["unroll", "zoom", "fade", "slide", "none"]
    function animName(id: string): string { return I18n.t("LAUNCH_ANIM_" + String(id).toUpperCase()); }
    function pickAnim(): void {
        ShellState.askPick(I18n.t("LAUNCH_ANIM"),
            root.animKinds.map(k => ({ value: k, label: root.animName(k), hint: k === Settings.data.launcherAnim ? I18n.t("ACTIVE") : "" })),
            Settings.data.launcherAnim, v => Settings.data.launcherAnim = v);
    }
    // The type is a preset; every detailed option below can still be changed.
    function setType(v: string): void {
        Settings.data.launcherType = v;
        if (v === "start") {
            Settings.data.launcherCategories = true;
            Settings.data.launcherCatPos = "left";
            Settings.data.launcherView = "list";
        } else {
            Settings.data.launcherCategories = false;
            Settings.data.launcherView = "icons";
        }
    }
    Cmd { id: defs; onDone: out => { try { root.defaults = JSON.parse(out); } catch (e) {} } }
    Cmd {
        id: auto
        onDone: out => { try { root.startup = JSON.parse(out); } catch (e) {} }
    }
    Cmd { id: act; onDone: root.refresh() }
    Component.onCompleted: refresh()

    function appName(cat: string, id: string): string {
        return (defaults[cat]?.apps ?? []).find(a => a.id === id)?.name ?? (id ? id.replace(/\.desktop$/, "") : I18n.t("NONE"));
    }

    CcCard {
        width: root.w
        title: I18n.t("DEFAULT_APPS")
        Repeater {
            model: root.categories
            CcRow {
                required property var modelData
                required property int index
                icon: modelData.icon
                label: I18n.t(modelData.label)
                hint: modelData.id === "music" ? I18n.t("APP_MUSIC_HINT") : ""
                value: root.appName(modelData.id, root.defaults[modelData.id]?.current ?? "")
                clickable: (root.defaults[modelData.id]?.apps.length ?? 0) > 0
                separator: index < root.categories.length - 1
                onClicked: ShellState.askPick(I18n.t(modelData.label),
                    root.defaults[modelData.id].apps.map(a => ({ value: a.id, label: a.name, hint: a.id })),
                    root.defaults[modelData.id].current,
                    id => act.run([root.bin + "qs-defaults", "set", modelData.id, id]))
            }
        }
    }

    CcCard {
        width: root.w
        title: I18n.t("AT_STARTUP")
        hint: I18n.t("AUTOSTART_HINT")
        Repeater {
            model: root.startup.entries
            CcRow {
                required property var modelData
                icon: "󰐊"
                label: modelData.name
                hint: modelData.installed ? modelData.command : I18n.t("APP_NOT_INSTALLED")
                Row {
                    spacing: 8
                    Toggle {
                        anchors.verticalCenter: parent.verticalCenter
                        checked: modelData.enabled
                        onToggled: act.run([root.bin + "qs-defaults", "startup", modelData.enabled ? "off" : "on", modelData.file])
                    }
                    CcButton {
                        icon: "󰩹"
                        text: ""
                        onClicked: ShellState.askConfirm(I18n.t("AUTOSTART_REMOVE_ASK"), modelData.name, I18n.t("REMOVE"),
                                                         () => act.run([root.bin + "qs-defaults", "startup", "remove", modelData.file]))
                    }
                }
            }
        }
        CcRow {
            icon: "󰐕"
            label: I18n.t("ADD_APP")
            clickable: true
            separator: false
            onClicked: ShellState.askPick(I18n.t("LAUNCH_AT_STARTUP"), root.startup.apps.map(a => ({ value: a.id, label: a.name, hint: a.comment })), "",
                id => act.run([root.bin + "qs-defaults", "startup", "add", id]))
        }
    }
    CcCard {
        width: root.w
        title: I18n.t("LAUNCHER")
        hint: I18n.t("LAUNCH_TYPE_HINT")
        CcRow {
            icon: "󰀻"
            label: I18n.t("LAUNCH_TYPE")
            Segmented {
                width: 300
                options: [{ icon: "", label: I18n.t("LAUNCH_PAD") }, { icon: "", label: I18n.t("LAUNCH_START") }]
                currentIndex: Settings.data.launcherType === "start" ? 1 : 0
                onSelected: i => root.setType(i === 1 ? "start" : "pad")
            }
        }
        CcRow {
            icon: "󰑓"
            label: I18n.t("LAUNCH_ANIM")
            value: root.animName(Settings.data.launcherAnim)
            clickable: true
            onClicked: root.pickAnim()
        }
        CcRow {
            icon: "󰕧"
            label: I18n.t("LAUNCH_VIEW")
            Segmented {
                width: 220
                options: [{ icon: "", label: I18n.t("LAUNCH_VIEW_ICONS") }, { icon: "", label: I18n.t("LAUNCH_VIEW_LIST") }]
                currentIndex: Settings.data.launcherView === "list" ? 1 : 0
                onSelected: i => Settings.data.launcherView = i === 1 ? "list" : "icons"
            }
        }
        CcRow {
            icon: "󰍉"
            label: I18n.t("LAUNCH_SEARCH_FIELD")
            hint: I18n.t("LAUNCH_SEARCH_FIELD_HINT")
            Toggle {
                checked: Settings.data.launcherSearch
                onToggled: Settings.data.launcherSearch = !Settings.data.launcherSearch
            }
        }
        CcRow {
            icon: "󰓫"
            label: I18n.t("LAUNCH_CATEGORIES")
            hint: I18n.t("LAUNCH_CATEGORIES_HINT")
            Toggle {
                checked: Settings.data.launcherCategories
                onToggled: Settings.data.launcherCategories = !Settings.data.launcherCategories
            }
        }
        CcRow {
            icon: "󰉋"
            label: I18n.t("LAUNCH_CAT_POS")
            opacity: Settings.data.launcherCategories ? 1 : 0.45
            Segmented {
                width: 220
                enabled: Settings.data.launcherCategories
                options: [{ icon: "", label: I18n.t("LAUNCH_CAT_LEFT") }, { icon: "", label: I18n.t("LAUNCH_CAT_TOP") }]
                currentIndex: Settings.data.launcherCatPos === "top" ? 1 : 0
                onSelected: i => Settings.data.launcherCatPos = i === 1 ? "top" : "left"
            }
        }
        CcRow {
            icon: "󰱼"
            label: I18n.t("LAUNCH_FILES")
            hint: I18n.t("LAUNCH_FILES_HINT")
            separator: false
            Toggle {
                checked: Settings.data.launcherFiles
                onToggled: Settings.data.launcherFiles = !Settings.data.launcherFiles
            }
        }
    }
    Text {
        leftPadding: 4
        text: I18n.t("APPS_PER_DESKTOP")
        color: Theme.fgDim
        font.family: Theme.font
        font.pixelSize: Theme.fontSize - 1
        font.weight: Font.DemiBold
        font.letterSpacing: 0.3
    }
    CcAppTags { width: root.w }
}
