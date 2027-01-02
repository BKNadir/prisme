pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Réglages de l'interface, modifiables depuis le panneau « Réglages » (qs ipc call panel toggle settings).
// Enregistrés dans ~/.config/quickshell/settings.json ; la partie Hyprland est exportée dans
// ~/.config/hypr/qs-settings.lua, lu par hyprland.lua, puis Hyprland est rechargé.
Singleton {
    id: root

    // Palettes d'accent : [couleur principale, couleur secondaire du dégradé]
    readonly property var accents: ({
        "bleu":   ["#8ab4ff", "#c4a7ff"],
        "violet": ["#c4a7ff", "#f5a8e0"],
        "rose":   ["#ff9ec7", "#ffb38a"],
        "vert":   ["#8fe3b0", "#7fd6e8"],
        "orange": ["#ffb86b", "#ff8f8f"],
        "cyan":   ["#7fdcf0", "#8ab4ff"],
        "or":     ["#ffd479", "#ffb86b"],
        "rouge":  ["#ff8a8a", "#ff9ec7"],
        "menthe": ["#8ff0d0", "#a6e3a1"],
        "indigo": ["#9f9cff", "#7fdcf0"]
    })
    readonly property var accentNames: ["bleu", "violet", "rose", "vert", "orange", "cyan", "or", "rouge", "menthe", "indigo"]

    // The colors the wallpaper gives, when they could be read
    function wallpaperPair(): var {
        const a = adapter.wallpaperColor1, b = adapter.wallpaperColor2;
        const ok = /^#[0-9a-fA-F]{6}$/.test(a) && /^#[0-9a-fA-F]{6}$/.test(b);
        return ok ? [a, b] : null;
    }

    readonly property var fileColumnOrder: [
        "extension", "size", "type", "mime", "permissions", "mode",
        "owner", "group", "uid", "gid", "links",
        "modified", "created", "accessed", "changed", "target", "inode"
    ]
    function cleanColumns(value): string {
        const parts = String(value ?? "").split(",");
        return root.fileColumnOrder.filter(k => parts.includes(k)).join(",");
    }
    readonly property alias data: adapter

    // The accent colors follow the wallpaper: computed from it when it changes, else the chosen palette.
    // On an OLED screen they lose their color: grey, as on a black surface.
    function greyHex(hex: string, mix: real): string {
        const c = Qt.color(hex);
        const v = 0.299 * c.r + 0.587 * c.g + 0.114 * c.b;
        const f = x => Math.round(Math.max(0, Math.min(1, v + (x - v) * mix)) * 255).toString(16).padStart(2, "0");
        return "#" + f(c.r) + f(c.g) + f(c.b);
    }
    readonly property var accentPair: {
        if (adapter.accentSource !== "wallpaper")
            return root.accents[adapter.accentSource] ?? root.accents[root.accents[adapter.accent] ? adapter.accent : "bleu"];
        return root.wallpaperPair() ?? (root.accents[adapter.accent] ?? root.accents["bleu"]);
    }

    // OLED mode, screen by screen: an LCD beside an OLED keeps its colors.
    // An entry of oledScreens always wins; the legacy common value only serves screens never set.
    function oledOn(name: string): bool {
        const m = Displays.live.find(m => m.name === name);
        if (!m) return false;
        const own = adapter.oledScreens?.[m.id];
        if (own !== undefined) return !!own;
        if (!adapter.oled) return false;
        return /^(eDP|DSI|LVDS)/.test(name) || !Displays.live.some(m => m.internal);
    }
    // What goes with it on one screen: "pixelShift" or "blackWallpaper". The common value serves screens never set.
    function oledOption(name: string, option: string): bool {
        const m = Displays.live.find(m => m.name === name);
        if (!m) return false;
        return adapter.oledOptions?.[m.id]?.[option] ?? adapter[option];
    }
    function setOledOption(name: string, option: string, on: bool): void {
        const me = Displays.live.find(m => m.name === name);
        if (!me) return;
        const all = Object.assign({}, adapter.oledOptions);
        for (const m of Displays.live) all[m.id] = Object.assign({}, all[m.id], { [option]: m === me ? on : oledOption(m.name, option) });
        adapter.oledOptions = all;
        // The login screen only knows the common value.
        const black = Displays.live.filter(m => oledOn(m.name));
        adapter[option] = black.length > 0 ? black.every(m => all[m.id][option]) : on;
    }
    // Switch for one screen, whatever the others do. The legacy common value follows "at least one screen".
    function switchOled(name: string): void {
        const me = Displays.live.find(m => m.name === name);
        if (!me) return;
        const on = !oledOn(name), all = Object.assign({}, adapter.oledScreens);
        const others = Displays.live.filter(m => m !== me);
        const black = others.some(m => oledOn(m.name));
        if (on && !adapter.oled) others.forEach(m => all[m.id] = false);
        all[me.id] = on;
        if (!on && !black) delete all[me.id];      // so that turning the mode on again works here
        adapter.oledScreens = all;
        if (on !== adapter.oled && !black) adapter.oled = on;
    }
    readonly property var blackScreens: Displays.live.filter(m => !m.disabled && oledOn(m.name)).map(m => m.name)
    readonly property bool anyOled: blackScreens.length > 0
    readonly property string blackLua: "oled_screens = {" + blackScreens.map(n => JSON.stringify(n)).join(", ") + "}"
    onBlackScreensChanged: {
        const on = blackScreens.length > 0;
        if (Displays.live.length > 0 && adapter.oled !== on) adapter.oled = on;
    }
    onBlackLuaChanged: if (Displays.live.length > 0 && hyprFile.text().indexOf(blackLua) < 0) hyprExport.restart()
    // Blur and shadows are the compositor's, for every screen at once: off only when all are black.
    readonly property bool allBlack: Displays.live.length > 0 && Displays.live.every(m => m.disabled || oledOn(m.name))
    onAllBlackChanged: if (Displays.live.length > 0 && hyprFile.text().indexOf("oled = " + allBlack) < 0) hyprExport.restart()

    FileView {
        id: vconsole
        path: "/etc/vconsole.conf"
        blockLoading: true
        printErrors: false
    }
    // Keyboard chosen when the system was installed: "LAYOUT" or "VARIANT"
    function systemKeyboard(what: string): string {
        return (vconsole.text() ?? "").match(new RegExp("^XKB" + what + "=[\"']?([\\w,-]*)", "m"))?.[1] ?? "";
    }

    FileView {
        id: file
        path: Quickshell.shellPath("settings.json")
        watchChanges: true
        blockLoading: true      // never export or save defaults before the saved settings are read
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            if (!["islands", "unified", "island", "island_attached", "full", "side_islands"].includes(adapter.barMode)) adapter.barMode = "islands";
            if (!["popin", "zoom", "fade", "slide", "gnome", "none"].includes(adapter.winOpenAnim)) adapter.winOpenAnim = "popin";
            if (!["popin", "zoom", "fade", "slide", "gnome", "none"].includes(adapter.winCloseAnim)) adapter.winCloseAnim = "popin";
            if (!["details", "small", "large"].includes(adapter.filesView)) adapter.filesView = "details";
            if (typeof adapter.filesColumns !== "string") adapter.filesColumns = "size,type,modified";
            else adapter.filesColumns = root.cleanColumns(adapter.filesColumns);
            hyprExport.restart();
        }
        onAdapterUpdated: {
            const on = Displays.live.some(m => !m.disabled && oledOn(m.name));
            if (Displays.live.length > 0 && adapter.oled !== on) adapter.oled = on;
            writeAdapter();
            hyprExport.restart();
            GreeterSync.schedule();
        }
        onLoadFailed: writeAdapter()

        JsonAdapter {
            id: adapter

            // Apparence
            property string accent: "bleu"       // fallback when no wallpaper color is known
            property string accentSource: "wallpaper"  // wallpaper | a palette name (see Settings.accents)
            property string windowStyle: "glass" // glass | solid | neon | retro | minimal | aurora
            property string wallpaperColor1: ""  // computed from the wallpaper (bin/qs-wallpaper-color)
            property string wallpaperColor2: ""
            property real transparency: 0.58     // opacité des surfaces en verre (0.3 – 0.95)
            property int radius: 22              // arrondis des cartes
            property real textScale: 1.0         // 0.85 – 1.25

            // Effets
            property string animations: "liquide"  // liquide | rapide | aucune
            property string winOpenAnim: "popin"   // popin | zoom | fade | slide | gnome | none
            property string winCloseAnim: "popin"  // popin | zoom | fade | slide | gnome | none
            property bool glassBlur: true          // flou « verre » (réfraction) de Hyprland
            property bool wobble: false            // fenêtres élastiques

            // Fenêtres
            property int gaps: 8

            // Barre
            property string barMode: "islands"     // islands | unified | island | island_attached | full | side_islands
            property string barPosition: "top"     // top | bottom
            property bool showMedia: true
            property bool clockSeconds: false
            property bool showWeather: true
            property string weatherCity: ""        // empty: the city of the time zone
            property string weatherUnit: "auto"    // auto | c | f
            property bool weatherColor: true       // false: shades of the theme's colors, never moving
            property bool weatherAnimated: true    // in color only
            property bool batteryPercent: true

            // Écran OLED
            property bool oled: false              // noir pur, sans transparence
            property var oledScreens: ({})         // per screen, by its id: true | false; unset: only the built-in one
            property var oledOptions: ({})         // per screen, by its id: { pixelShift, blackWallpaper }
            property bool pixelShift: true         // décale légèrement la barre (anti-marquage)
            property bool blackWallpaper: false    // fond d'écran noir
            property bool dimInactive: false       // assombrit les fenêtres inactives

            // Tablette (portable convertible)
            property string tabletMode: "auto"     // auto (écran replié) | tablette | pc
            property string autoRotate: "tablette" // tablette | toujours | jamais
            property bool tabletUi: true           // interface agrandie pour le tactile en mode tablette
            property bool tabletDisableInputs: true // clavier et pavé tactile coupés quand l'écran est replié
            property bool tabletKeepLayout: true   // rotation : côte à côte → l'un au-dessus de l'autre
            property bool oskAuto: true            // clavier tactile automatique (lanceur, mots de passe)
            property string oskLayout: "auto"      // clavier tactile : auto | be | azerty | qwerty | qwertz | ru | uk | el | he | ar
            property string rotationCalib: ""      // positions étalonnées (JSON [{x, y, t}]), vide = défaut
            property bool calibrationAsked: false  // assistant déjà proposé automatiquement

            // Langue et horloge
            property string language: "auto"      // auto (langue du système) | fr | en | …
            property bool clock24h: true

            // Batterie : limite de charge (60 à 100 %, par pas de 10)
            property int batteryChargeLimit: 100

            // Inactivité (minutes, 0 = jamais)
            property int idleLock: 10
            property int idleScreenOff: 11
            property int idleSuspend: 30
            property bool lockOnSuspend: true
            property int lidDelay: 5               // seconds to answer once the lid is closed with another screen on, 0 = stays on
            property bool faceUnlock: true         // once a face is known
            property bool fingerUnlock: true       // once a finger is known

            // Clavier
            property string kbLayout: root.systemKeyboard("LAYOUT") || "us"     // until chosen: the system's
            property string kbVariant: root.systemKeyboard("VARIANT")
            property int repeatRate: 25            // répétitions par seconde
            property int repeatDelay: 600          // ms avant répétition
            property bool numlock: true

            // Pavé tactile et souris
            property bool touchpadTap: true
            property bool naturalScroll: false
            property bool touchpadDwt: true        // désactivé pendant la frappe
            property real touchpadSpeed: 0         // -1 … 1
            property real mouseSpeed: 0            // -1 … 1
            property string mouseAccel: "adaptive" // adaptive | flat
            property bool mouseNatural: false

            // Écran interne
            property string displayMode: ""        // "" and 0: fitted to the screen
            property real displayScale: 0
            property bool nightLight: false
            property int nightTemp: 4000           // kelvins

            // Notifications
            property bool notifySound: false
            property string notifyPlace: "right"   // see Notes.places
            property string notifyStyle: "glass"   // see Notes.styles
            property string notifyMotion: "slide"  // see Notes.motions
            property string notifySoundFile: "chime"   // id d'un son inclus ou chemin absolu personnalisé

            // Zone de notification : ordre et icônes cachées (listes JSON d'identifiants)
            property string trayOrder: "[]"
            property string trayHidden: "[]"
            property bool trayDrag: true           // glisser-déposer des icônes dans la barre

            // Right island: order and hidden icons, see BarIcons
            property string barOrder: "[]"
            property string barHidden: "[]"

            // Launcher
            property bool launcherFiles: false     // its search finds the files of the home folder too
            property string launcherType: "pad"    // pad (centered) | start (unrolls from the left island)
            property bool launcherSearch: true     // show the search field
            property bool launcherCategories: false // filter applications by category
            property string launcherCatPos: "left" // left | top
            property string launcherView: "icons"  // icons | list
            property string launcherAnim: "unroll" // unroll | zoom | fade | slide | none

            // File manager
            property bool filesPeek: true          // preview of the selected file, beside the list
            property int filesPeekWidth: 360       // its width, dragged by its edge
            property string filesView: "details"   // details | small | large
            property string filesColumns: "size,type,modified"  // fields of the detailed list

            // My Phone
            property bool phoneCallPause: true     // pauses the music of this computer during a call
            property bool phoneBatteryAlert: true  // tells when the phone's battery is low
            property bool phoneAwayLock: false     // locks when Bluetooth loses the phone and nobody is here

            // Accessibilité et thèmes des applications
            property int cursorSize: 24
            property string uiFont: "Fira Sans"
            property string iconFont: "FiraCode Nerd Font"
            property string terminalFont: "JetBrainsMono Nerd Font"
            property string iconTheme: "Papirus"
            property string cursorTheme: "Bibata-Modern-Ice"
            property bool appsDark: true           // applications GTK / Qt en sombre (compatibilité)
            property string appThemeMode: "auto"   // auto | light | dark | oled (applications)
        }
    }

    // ---- Export vers Hyprland (regroupé pour éviter un rechargement à chaque mouvement de curseur)
    Timer {
        id: hyprExport
        interval: 450
        onTriggered: {
            const a = root.accentPair;
            const lua = "-- Généré par Quickshell (panneau Réglages). Ne pas modifier à la main.\n"
                + "return {\n"
                + "    accent = \"" + a[0].slice(1) + "\",\n"
                + "    accent2 = \"" + a[1].slice(1) + "\",\n"
                + "    glass = " + (adapter.glassBlur && !root.allBlack) + ",\n"
                + "    wobble = " + adapter.wobble + ",\n"
                + "    gaps = " + adapter.gaps + ",\n"
                + "    rounding = " + (adapter.windowStyle === "retro" ? 0 : Math.max(0, adapter.radius - 8)) + ",\n"
                + "    animations = \"" + adapter.animations + "\",\n"
                + "    win_open_anim = " + JSON.stringify(adapter.winOpenAnim) + ",\n"
                + "    win_close_anim = " + JSON.stringify(adapter.winCloseAnim) + ",\n"
                + "    oled = " + root.allBlack + ",\n"
                + "    " + root.blackLua + ",\n"
                + "    dim_inactive = " + adapter.dimInactive + ",\n"
                + "    kb_layout = " + JSON.stringify(adapter.kbLayout) + ",\n"
                + "    kb_variant = " + JSON.stringify(adapter.kbVariant) + ",\n"
                + "    repeat_rate = " + adapter.repeatRate + ",\n"
                + "    repeat_delay = " + adapter.repeatDelay + ",\n"
                + "    numlock = " + adapter.numlock + ",\n"
                + "    tap = " + adapter.touchpadTap + ",\n"
                + "    natural_scroll = " + adapter.naturalScroll + ",\n"
                + "    dwt = " + adapter.touchpadDwt + ",\n"
                + "    touchpad_speed = " + adapter.touchpadSpeed.toFixed(2) + ",\n"
                + "    mouse_speed = " + adapter.mouseSpeed.toFixed(2) + ",\n"
                + "    mouse_accel = " + JSON.stringify(adapter.mouseAccel) + ",\n"
                + "    mouse_natural = " + adapter.mouseNatural + ",\n"
                + "    display_mode = " + JSON.stringify(adapter.displayMode) + ",\n"
                + "    display_scale = " + adapter.displayScale + ",\n"
                + "    cursor_size = " + adapter.cursorSize + ",\n"
                + "    cursor_theme = " + JSON.stringify(adapter.cursorTheme) + ",\n"
                + "}\n";
            hyprFile.setText(lua);
            reloadHypr.running = true;
            applyTheme.running = false;
            const appMode = adapter.appThemeMode;
            const appDark = appMode === "light" ? false
                : (appMode === "dark" || appMode === "oled") ? true
                : (root.anyOled || adapter.appsDark);
            applyTheme.command = [Quickshell.env("HOME") + "/.local/bin/qs-apply-theme", adapter.iconTheme,
                                  adapter.cursorTheme, String(adapter.cursorSize), appDark ? "dark" : "light",
                                  a[0], a[1], String(adapter.transparency),
                                  // 2: some screens only; the compositor makes the terminal opaque there
                                  root.allBlack || appMode === "oled" ? "1" : root.anyOled ? "2" : "0",
                                  adapter.uiFont, adapter.iconFont, adapter.terminalFont];
            applyTheme.running = true;
        }
    }

    FileView {
        id: hyprFile
        path: Quickshell.env("HOME") + "/.config/hypr/qs-settings.lua"
        printErrors: false
        blockLoading: false
    }

    Process { id: applyTheme }

    Process {
        id: reloadHypr
        command: ["sh", "-c", "sleep 0.2; hyprctl reload >/dev/null"]
    }

    // qs ipc call settings set oled true   |   qs ipc call settings toggle oled
    IpcHandler {
        target: "settings"
        // Ouvre les réglages sur une catégorie : apparence | animations | fenetres | barre | oled
        function open(tab: string): void {
            if (tab !== "") ShellState.settingsTab = ({ animations: "apparence", fenetres: "apparence" })[tab] ?? tab;
            if (ShellState.panel !== "settings") ShellState.togglePanel("settings");
        }
        function set(key: string, value: string): void {
            if (!(key in adapter)) return;
            let v = value;
            try { v = JSON.parse(value); } catch (e) {}
            if (key === "oled") {
                const on = v === true;
                const all = {};
                for (const m of Displays.live) all[m.id] = on;
                adapter.oledScreens = all;
                adapter.oled = on;
                return;
            }
            if (key === "winOpenAnim" || key === "winCloseAnim") {
                if (!["popin", "zoom", "fade", "slide", "gnome", "none"].includes(v)) return;
            }
            if (key === "filesView" && !["details", "small", "large"].includes(v)) return;
            if (key === "filesColumns") v = root.cleanColumns(v);
            adapter[key] = v;
        }
        function toggle(key: string): void {
            if (key === "oled") { set("oled", adapter.oled ? "false" : "true"); return; }
            if (key in adapter && typeof adapter[key] === "boolean") adapter[key] = !adapter[key];
        }
        function get(key: string): string { return JSON.stringify(adapter[key]); }
    }

    // The colors of the wallpaper, looked for again when it changes
    Process {
        id: colorOf
        command: ["sh", "-c", "[ -n \"$1\" ] || exit 1; \"$HOME/.local/bin/qs-wallpaper-color\" \"$1\"", "sh", WallpaperState.path]
        stdout: StdioCollector {
            onStreamFinished: {
                const p = text.trim().split(/\s+/);
                const a = /^#[0-9a-fA-F]{6}$/.test(p[0] ?? "") ? p[0] : "";
                const b = /^#[0-9a-fA-F]{6}$/.test(p[1] ?? "") ? p[1] : "";
                if (adapter.wallpaperColor1 !== a) adapter.wallpaperColor1 = a;
                if (adapter.wallpaperColor2 !== b) adapter.wallpaperColor2 = b;
                hyprExport.restart();
            }
        }
    }
    Connections {
        target: WallpaperState
        function onPathChanged() { if (colorOf.running) colorOf.running = false; colorOf.running = true; }
    }
    Timer { interval: 600; running: true; onTriggered: if (WallpaperState.path !== "") colorOf.running = true }

    Component.onCompleted: GreeterSync.schedule()

    function reset(): void {
        adapter.accent = "bleu";
        adapter.accentSource = "wallpaper";
        adapter.windowStyle = "glass";
        adapter.wallpaperColor1 = "";
        adapter.wallpaperColor2 = "";
        adapter.transparency = 0.58;
        adapter.radius = 22;
        adapter.textScale = 1.0;
        adapter.animations = "liquide";
        adapter.winOpenAnim = "popin";
        adapter.winCloseAnim = "popin";
        adapter.glassBlur = true;
        adapter.wobble = false;
        adapter.gaps = 8;
        adapter.barMode = "islands";
        adapter.barPosition = "top";
        adapter.showMedia = true;
        adapter.clockSeconds = false;
        adapter.showWeather = true;
        adapter.weatherColor = true;
        adapter.weatherAnimated = true;
        adapter.batteryPercent = true;
        adapter.oled = false;
        adapter.oledScreens = ({});
        adapter.oledOptions = ({});
        adapter.appThemeMode = "auto";
        adapter.pixelShift = true;
        adapter.blackWallpaper = false;
        adapter.dimInactive = false;
        adapter.tabletMode = "auto";
        adapter.autoRotate = "tablette";
        adapter.tabletUi = true;
        adapter.tabletDisableInputs = true;
        adapter.tabletKeepLayout = true;
        adapter.oskAuto = true;
        adapter.clock24h = true;
        adapter.batteryChargeLimit = 100;
        adapter.cursorSize = 24;
        adapter.uiFont = "Fira Sans";
        adapter.iconFont = "FiraCode Nerd Font";
        adapter.terminalFont = "JetBrainsMono Nerd Font";
        adapter.filesView = "details";
        adapter.filesColumns = "size,type,modified";
        // rotationCalib est conservé : l'étalonnage dépend du matériel, pas des goûts
    }
}
