import QtQuick
import Quickshell
import Quickshell.Hyprland

// Panneau « Réglages » : paramètres principaux de l'interface (enregistrés dans settings.json).
Column {
    id: root

    readonly property var s: Settings.data
    // Dans le centre de contrôle : une seule catégorie, sans en-tête ni onglets
    property string fixedTab: ""
    // The OLED options are about the screen the panel was opened on; the settings' screen page has them for each one.
    readonly property string screenName: QsWindow.window?.screen?.name || Hyprland.focusedMonitor?.name || Displays.live[0]?.name || ""
    readonly property bool black: Settings.oledOn(screenName)
    spacing: 10

    // --- Composants locaux -------------------------------------------------
    component PageHint: Text {
        width: root.width
        bottomPadding: 2
        wrapMode: Text.WordWrap
        color: Theme.fgDim
        font.family: Theme.font
        font.pixelSize: Theme.fontSize - 2
    }

    component Section: Text {
        width: root.width
        topPadding: 8
        color: Theme.fgDim
        font.family: Theme.font
        font.pixelSize: Theme.fontSize - 2
        font.weight: Font.Bold
        font.capitalization: Font.AllUppercase
        font.letterSpacing: 0.6
    }

    component SwitchRow: Item {
        id: sw
        property string icon: ""
        property string label: ""
        property string hint: ""
        property bool checked: false
        signal toggled()
        width: root.width
        height: hint !== "" ? 46 : 36
        opacity: enabled ? 1 : 0.4
        Behavior on opacity { NumberAnimation { duration: Animations.med } }

        Text {
            id: swIcon
            anchors.left: parent.left
            anchors.leftMargin: 4
            anchors.verticalCenter: parent.verticalCenter
            width: 22
            text: sw.icon
            color: Theme.fg
            font.family: Theme.iconFont
            font.pixelSize: 15
        }
        Column {
            anchors.left: swIcon.right
            anchors.leftMargin: 10
            anchors.right: tg.left
            anchors.rightMargin: 10
            anchors.verticalCenter: parent.verticalCenter
            Text {
                width: parent.width
                elide: Text.ElideRight
                text: sw.label
                color: Theme.fg
                font.family: Theme.font
                font.pixelSize: Theme.fontSize
            }
            Text {
                width: parent.width
                visible: sw.hint !== ""
                elide: Text.ElideRight
                text: sw.hint
                color: Theme.fgDim
                font.family: Theme.font
                font.pixelSize: Theme.fontSize - 3
            }
        }
        Toggle {
            id: tg
            anchors.right: parent.right
            anchors.rightMargin: 2
            anchors.verticalCenter: parent.verticalCenter
            checked: sw.checked
            onToggled: if (sw.enabled) sw.toggled()
        }
    }

    component SliderRow: Item {
        id: sr
        property string icon: ""
        property string label: ""
        property real value: 0        // 0..1
        property string valueText: ""
        signal moved(real v)
        width: root.width
        height: 52

        Text {
            id: srIcon
            anchors.left: parent.left
            anchors.leftMargin: 4
            anchors.top: parent.top
            anchors.topMargin: 4
            width: 22
            text: sr.icon
            color: Theme.fg
            font.family: Theme.iconFont
            font.pixelSize: 15
        }
        Text {
            anchors.left: srIcon.right
            anchors.leftMargin: 10
            anchors.verticalCenter: srIcon.verticalCenter
            text: sr.label
            color: Theme.fg
            font.family: Theme.font
            font.pixelSize: Theme.fontSize
        }
        Text {
            anchors.right: parent.right
            anchors.rightMargin: 4
            anchors.verticalCenter: srIcon.verticalCenter
            text: sr.valueText
            color: Theme.fgDim
            font.family: Theme.font
            font.pixelSize: Theme.fontSize - 1
        }
        Slider {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.leftMargin: 36
            anchors.rightMargin: 4
            anchors.bottom: parent.bottom
            value: sr.value
            onMoved: v => sr.moved(v)
        }
    }

    readonly property var accentChoices: [
        { id: "wallpaper", label: I18n.t("ACCENT_AUTO"), pair: Settings.wallpaperPair() ?? (Settings.accents[root.s.accent] ?? Settings.accents.bleu) },
        { id: "bleu",   label: I18n.t("ACCENT_BLUE"),   pair: Settings.accents.bleu },
        { id: "violet", label: I18n.t("ACCENT_PURPLE"), pair: Settings.accents.violet },
        { id: "rose",   label: I18n.t("ACCENT_PINK"),   pair: Settings.accents.rose },
        { id: "vert",   label: I18n.t("ACCENT_GREEN"),  pair: Settings.accents.vert },
        { id: "orange", label: I18n.t("ACCENT_ORANGE"), pair: Settings.accents.orange },
        { id: "cyan",   label: I18n.t("ACCENT_CYAN"),   pair: Settings.accents.cyan },
        { id: "or",     label: I18n.t("ACCENT_GOLD"),   pair: Settings.accents.or },
        { id: "rouge",  label: I18n.t("ACCENT_RED"),    pair: Settings.accents.rouge },
        { id: "menthe", label: I18n.t("ACCENT_MINT"),   pair: Settings.accents.menthe },
        { id: "indigo", label: I18n.t("ACCENT_INDIGO"), pair: Settings.accents.indigo }
    ]
    readonly property var styleChoices: [
        { id: "glass",   label: I18n.t("STYLE_GLASS") },
        { id: "solid",   label: I18n.t("STYLE_SOLID") },
        { id: "neon",    label: I18n.t("STYLE_NEON") },
        { id: "retro",   label: I18n.t("STYLE_RETRO") },
        { id: "minimal", label: I18n.t("STYLE_MINIMAL") },
        { id: "aurora",  label: I18n.t("STYLE_AURORA") }
    ]
    readonly property var barStyleChoices: [
        { id: "islands", label: I18n.t("BAR_STYLE_ISLANDS") },
        { id: "unified", label: I18n.t("BAR_STYLE_UNIFIED") },
        { id: "island",  label: I18n.t("BAR_STYLE_ISLAND") },
        { id: "side_islands", label: I18n.t("BAR_STYLE_SIDE_ISLANDS") },
        { id: "full", label: I18n.t("BAR_STYLE_FULL") },
        { id: "island_attached", label: I18n.t("BAR_STYLE_ISLAND_ATTACHED") }
    ]

    component Swatch: Item {
        id: sw
        property string colorId: ""
        property string label: ""
        property var pair: ["#8ab4ff", "#c4a7ff"]
        property bool selected: false
        signal picked()
        width: 62
        height: 62

        Rectangle {
            anchors.top: parent.top
            anchors.topMargin: 1
            anchors.horizontalCenter: parent.horizontalCenter
            width: 38; height: 38; radius: 19
            color: "transparent"
            border.width: sw.selected ? 2 : 0
            border.color: Theme.fg
            Rectangle {
                anchors.centerIn: parent
                width: 30; height: 30; radius: 15
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop { position: 0; color: sw.pair[0] }
                    GradientStop { position: 1; color: sw.pair[1] }
                }
            }
        }
        Text {
            anchors.bottom: parent.bottom
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            elide: Text.ElideRight
            text: sw.label
            color: sw.selected ? Theme.fg : Theme.fgDim
            font.family: Theme.font
            font.pixelSize: Theme.fontSize - 3
            font.weight: sw.selected ? Font.DemiBold : Font.Normal
        }
        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: sw.picked()
        }
    }

    component WindowStyleCard: Item {
        id: card
        property string styleId: ""
        property string label: ""
        property bool selected: false
        signal picked()
        width: (root.width - 16) / 3
        height: 86

        Rectangle {
            anchors.fill: parent
            radius: Theme.radius
            color: card.selected ? Theme.accentSoft : Theme.surface
            border.width: card.selected ? 2 : 1
            border.color: card.selected ? Theme.accentOn(root.screenName) : Theme.border
        }
        Glass {
            anchors.top: parent.top
            anchors.topMargin: 9
            anchors.horizontalCenter: parent.horizontalCenter
            width: 72; height: 42
            radius: 10
            styleOverride: card.styleId
        }
        Text {
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 9
            anchors.horizontalCenter: parent.horizontalCenter
            text: card.label
            color: card.selected ? Theme.fg : Theme.fgDim
            font.family: Theme.font
            font.pixelSize: Theme.fontSize - 2
            font.weight: card.selected ? Font.DemiBold : Font.Normal
        }
        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: card.picked()
        }
    }

    // --- En-tête -----------------------------------------------------------
    PanelHeader { visible: root.fixedTab === ""; icon: "󰒓"; title: I18n.t("SETTINGS") }

    // --- Catégories ----------------------------------------------------------
    // La catégorie Tablette n'apparaît que si le PC a un accéléromètre ou un écran repliable / clavier détachable
    readonly property var allTabs: [
        { id: "apparence",  icon: "󰏘", label: I18n.t("APPEARANCE"), page: pageTheme },
        { id: "barre",      icon: "󱔓", label: I18n.t("BAR"),       page: pageBar },
        { id: "oled",       icon: "󰹑", label: "OLED",              page: pageOled },
        { id: "tablette",   icon: "󰓶", label: I18n.t("TABLET"),    page: pageTablet }
    ]
    readonly property var tabs: Tablet.supported ? allTabs : allTabs.filter(t => t.id !== "tablette")
    // The old categories now live inside the appearance page
    readonly property string tabId: ({ animations: "apparence", fenetres: "apparence" })[fixedTab !== "" ? fixedTab : ShellState.settingsTab] ?? (fixedTab !== "" ? fixedTab : ShellState.settingsTab)
    readonly property int tabIndex: Math.max(0, tabs.findIndex(t => t.id === tabId))
    property int previousIndex: tabIndex

    Segmented {
        visible: root.fixedTab === ""
        width: root.width
        options: root.tabs
        currentIndex: root.tabIndex
        onSelected: i => {
            root.previousIndex = root.tabIndex;
            ShellState.settingsTab = root.tabs[i].id;
        }
    }

    // Page de la catégorie : glisse depuis la droite ou la gauche selon le sens de navigation
    Item {
        width: root.width
        implicitHeight: page.item?.implicitHeight ?? 0
        height: implicitHeight
        clip: true

        Loader {
            id: page
            width: parent.width
            sourceComponent: root.tabs[root.tabIndex].page
            onLoaded: {
                // In the control center the page already has the common animation
                if (root.fixedTab !== "") return;
                const dir = root.tabIndex >= root.previousIndex ? 1 : -1;
                if (Animations.animOn) {
                    item.opacity = 0;
                    item.x = dir * 36;
                    slideIn.restart();
                } else {
                    item.opacity = 1;
                    item.x = 0;
                }
            }
        }

        ParallelAnimation {
            id: slideIn
            NumberAnimation { target: page.item; property: "opacity"; to: 1; duration: Animations.med; easing.type: Easing.OutCubic }
            SpringAnimation { target: page.item; property: "x"; to: 0; spring: 4 * Animations.sk; damping: Math.min(1, 0.3 * Animations.dk); epsilon: 0.3 }
        }
    }

    Component {
        id: pageTheme
        Column {
            width: root.width
            spacing: 10
            PageHint { text: I18n.t("APPEARANCE_HINT") }

            Section { text: I18n.t("ACCENT_COLOR") }
            // Couleur choisie dans la palette, ou tirée du fond d'écran (grisée sur un écran OLED)
            Row {
                width: root.width
                height: 32
                spacing: 12
                leftPadding: 6
                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    width: 24; height: 24; radius: 12
                    gradient: Gradient {
                        orientation: Gradient.Horizontal
                        GradientStop { position: 0; color: Theme.accentOn(root.screenName) }
                        GradientStop { position: 1; color: Theme.accent2On(root.screenName) }
                    }
                }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: Theme.accentOn(root.screenName) + "  ·  " + Theme.accent2On(root.screenName)
                    color: Theme.fgDim
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSize - 1
                }
            }
            Flow {
                width: root.width
                spacing: 8
                Repeater {
                    model: root.accentChoices
                    delegate: Swatch {
                        required property var modelData
                        required property int index
                        colorId: modelData.id
                        label: modelData.label
                        pair: modelData.pair
                        selected: root.s.accentSource === modelData.id
                        onPicked: root.s.accentSource = modelData.id
                    }
                }
            }
            PageHint {
                text: root.s.accentSource === "wallpaper" ? I18n.t("ACCENT_WALLPAPER_HINT") : I18n.t("ACCENT_PALETTE_HINT")
            }

            Section { text: I18n.t("WINDOW_STYLE") }
            Flow {
                width: root.width
                spacing: 8
                Repeater {
                    model: root.styleChoices
                    delegate: WindowStyleCard {
                        required property var modelData
                        required property int index
                        styleId: modelData.id
                        label: modelData.label
                        selected: root.s.windowStyle === modelData.id
                        onPicked: root.s.windowStyle = modelData.id
                    }
                }
            }
            PageHint { text: I18n.t("STYLE_HINT") }

            SliderRow {
                icon: "󰂵"
                label: I18n.t("GLASS_OPACITY")
                enabled: !root.black      // only the screens in OLED mode keep opaque surfaces
                opacity: enabled ? 1 : 0.4
                value: (root.s.transparency - 0.3) / 0.65
                valueText: Math.round(root.s.transparency * 100) + "%"
                onMoved: v => root.s.transparency = Math.round((0.3 + v * 0.65) * 100) / 100
            }

            SliderRow {
                icon: "󰢡"
                label: I18n.t("ROUNDNESS")
                value: (root.s.radius - 8) / 24
                valueText: root.s.radius + " px"
                onMoved: v => root.s.radius = Math.round(8 + v * 24)
            }

            SliderRow {
                icon: "󰛖"
                label: I18n.t("TEXT_SIZE")
                value: (root.s.textScale - 0.85) / 0.4
                valueText: Math.round(root.s.textScale * 100) + "%"
                onMoved: v => root.s.textScale = Math.round((0.85 + v * 0.4) * 20) / 20
            }

            Section { text: I18n.t("APPS") }
            Segmented {
                width: root.width
                readonly property var modes: ["auto", "light", "dark", "oled"]
                options: [
                    { icon: "󰁨", label: I18n.t("AUTO") },
                    { icon: "󰖙", label: I18n.t("LIGHT") },
                    { icon: "󰖔", label: I18n.t("DARK") },
                    { icon: "󰕰", label: "OLED" }
                ]
                currentIndex: Math.max(0, modes.indexOf(root.s.appThemeMode))
                onSelected: i => root.s.appThemeMode = modes[i]
            }
            Loader { width: parent.width; sourceComponent: pageAnim }
            Loader { width: parent.width; sourceComponent: pageWindows }
        }
    }

    Component {
        id: pageAnim
        Column {
            width: root.width
            spacing: 10
            PageHint { text: I18n.t("ANIMATIONS_HINT") }
            Segmented {
                width: root.width
                readonly property var modes: ["liquide", "rapide", "aucune"]
                options: [
                    { icon: "󰖌", label: I18n.t("LIQUID") },
                    { icon: "󱐋", label: I18n.t("FAST") },
                    { icon: "󰜺", label: I18n.t("NONE") }
                ]
                currentIndex: Math.max(0, modes.indexOf(root.s.animations))
                onSelected: i => root.s.animations = modes[i]
            }

            Section { text: I18n.t("WINDOW_ANIMATIONS") }
            PageHint { text: I18n.t("WINDOW_ANIMATIONS_HINT") }
            Text {
                width: root.width
                leftPadding: 4
                text: I18n.t("WIN_ANIM_OPEN")
                color: Theme.fg
                font.family: Theme.font
                font.pixelSize: Theme.fontSize - 1
                font.weight: Font.DemiBold
                opacity: !Animations.animOn ? 0.4 : 1
            }
            Segmented {
                width: root.width
                readonly property var modes: Animations.windowKinds
                opacity: !Animations.animOn ? 0.4 : 1
                options: [
                    { icon: "", label: I18n.t("WIN_ANIM_POP") },
                    { icon: "", label: I18n.t("WIN_ANIM_ZOOM") },
                    { icon: "", label: I18n.t("WIN_ANIM_FADE") },
                    { icon: "", label: I18n.t("WIN_ANIM_SLIDE") },
                    { icon: "", label: I18n.t("WIN_ANIM_UNFOLD") },
                    { icon: "", label: I18n.t("NONE") }
                ]
                currentIndex: Math.max(0, modes.indexOf(root.s.winOpenAnim))
                onSelected: i => { if (Animations.animOn) root.s.winOpenAnim = modes[i]; }
            }
            Text {
                width: root.width
                leftPadding: 4
                text: I18n.t("WIN_ANIM_CLOSE")
                color: Theme.fg
                font.family: Theme.font
                font.pixelSize: Theme.fontSize - 1
                font.weight: Font.DemiBold
                opacity: !Animations.animOn ? 0.4 : 1
            }
            Segmented {
                width: root.width
                readonly property var modes: Animations.windowKinds
                opacity: !Animations.animOn ? 0.4 : 1
                options: [
                    { icon: "", label: I18n.t("WIN_ANIM_POP") },
                    { icon: "", label: I18n.t("WIN_ANIM_ZOOM") },
                    { icon: "", label: I18n.t("WIN_ANIM_FADE") },
                    { icon: "", label: I18n.t("WIN_ANIM_SLIDE") },
                    { icon: "", label: I18n.t("WIN_ANIM_UNFOLD") },
                    { icon: "", label: I18n.t("NONE") }
                ]
                currentIndex: Math.max(0, modes.indexOf(root.s.winCloseAnim))
                onSelected: i => { if (Animations.animOn) root.s.winCloseAnim = modes[i]; }
            }
            Section { text: I18n.t("PREVIEW") }
            WinAnimPreview {
                width: root.width
                openKind: root.s.winOpenAnim
                closeKind: root.s.winCloseAnim
                active: Animations.animOn
            }

            SwitchRow {
                icon: "󰃟"
                label: I18n.t("GLASS_EFFECT")
                hint: I18n.t("GLASS_EFFECT_HINT")
                enabled: !root.black      // only the screens in OLED mode keep opaque surfaces
                checked: root.s.glassBlur
                onToggled: root.s.glassBlur = !root.s.glassBlur
            }
        }
    }

    Component {
        id: pageWindows
        Column {
            width: root.width
            spacing: 10
            PageHint { text: I18n.t("WIN_BEHAVIOR_HINT") }
            SwitchRow {
                icon: "󰖲"
                label: I18n.t("ELASTIC_WIN")
                hint: I18n.t("ELASTIC_WIN_HINT")
                checked: root.s.wobble
                onToggled: root.s.wobble = !root.s.wobble
            }
            SliderRow {
                icon: "󰕰"
                label: I18n.t("WIN_GAPS")
                value: root.s.gaps / 24
                valueText: root.s.gaps + " px"
                onMoved: v => root.s.gaps = Math.round(v * 24)
            }
            SwitchRow {
                icon: "󰌵"
                label: I18n.t("DIM_INACTIVE_WIN")
                checked: root.s.dimInactive
                onToggled: root.s.dimInactive = !root.s.dimInactive
            }
        }
    }

    Component {
        id: pageBar
        Column {
            width: root.width
            spacing: 10
            PageHint { text: I18n.t("BAR_HINT") }
            Segmented {
                width: root.width
                options: [{ icon: "󱔓", label: I18n.t("BAR_TOP") }, { icon: "󱂩", label: I18n.t("BAR_BOTTOM") }]
                currentIndex: root.s.barPosition === "bottom" ? 1 : 0
                onSelected: i => root.s.barPosition = i === 0 ? "top" : "bottom"
            }
            Flow {
                width: root.width
                spacing: 8
                Repeater {
                    model: root.barStyleChoices
                    delegate: BarStyleCard {
                        required property var modelData
                        width: (root.width - 16) / 3
                        styleId: modelData.id
                        label: modelData.label
                        selected: (root.s.barMode ?? "islands") === modelData.id
                        onPicked: root.s.barMode = modelData.id
                    }
                }
            }
            SwitchRow {
                icon: "󰎈"
                label: I18n.t("NOW_PLAYING")
                checked: root.s.showMedia
                onToggled: root.s.showMedia = !root.s.showMedia
            }
            SwitchRow {
                icon: "󰖕"
                label: I18n.t("WEATHER")
                checked: root.s.showWeather
                onToggled: root.s.showWeather = !root.s.showWeather
            }
            Column {
                visible: root.s.showWeather
                width: parent.width
                spacing: 10
                leftPadding: 36
                CcRow {
                    width: parent.width - 36
                    label: I18n.t("WEATHER_CITY")
                    hint: Weather.unknown ? I18n.t("WEATHER_CITY_UNKNOWN") : I18n.t("WEATHER_CITY_HINT")
                    separator: false
                    CcField {
                        width: Math.min(200, root.width * 0.42)
                        placeholder: Weather.place?.name ?? ""
                        Component.onCompleted: text = root.s.weatherCity
                        onAccepted: city => root.s.weatherCity = city.trim()
                        input.onActiveFocusChanged: if (!input.activeFocus) root.s.weatherCity = text.trim()
                    }
                }
                Segmented {
                    width: parent.width - 36
                    readonly property var units: ["auto", "c", "f"]
                    options: [{ icon: "󰔏", label: I18n.t("AUTO") }, { icon: "󰔄", label: "Celsius" }, { icon: "󰔅", label: "Fahrenheit" }]
                    currentIndex: Math.max(0, units.indexOf(root.s.weatherUnit))
                    onSelected: i => root.s.weatherUnit = units[i]
                }
                Segmented {
                    width: parent.width - 36
                    options: [{ icon: "󰏘", label: I18n.t("WEATHER_COLOR") }, { icon: "󰌁", label: I18n.t("WEATHER_MONO") }]
                    currentIndex: root.s.weatherColor ? 0 : 1
                    onSelected: i => root.s.weatherColor = i === 0
                }
                SwitchRow {
                    width: parent.width - 36
                    visible: root.s.weatherColor
                    icon: "󰐊"
                    label: I18n.t("WEATHER_ANIMATED")
                    checked: root.s.weatherAnimated
                    onToggled: root.s.weatherAnimated = !root.s.weatherAnimated
                }
            }
            SwitchRow {
                icon: "󰥔"
                label: I18n.t("CLOCK_SECONDS")
                checked: root.s.clockSeconds
                onToggled: root.s.clockSeconds = !root.s.clockSeconds
            }
            SwitchRow {
                icon: "󰁹"
                label: I18n.t("BATTERY_PERCENT")
                checked: root.s.batteryPercent
                onToggled: root.s.batteryPercent = !root.s.batteryPercent
            }
            TraySettings { width: root.width }
        }
    }

    Component {
        id: pageOled
        Column {
            width: root.width
            spacing: 10
            PageHint { text: I18n.t("OLED_HINT") }
            SwitchRow {
                icon: "󰹑"
                label: I18n.t("OLED_MODE")
                hint: I18n.t(Displays.live.length > 1 ? "OLED_ON_SCREEN_HINT" : "OLED_MODE_HINT")
                checked: root.black
                onToggled: Settings.switchOled(root.screenName)
            }
            SwitchRow {
                icon: "󰆾"
                label: I18n.t("ANTI_BURN_IN")
                hint: I18n.t("ANTI_BURN_IN_HINT")
                enabled: root.black
                checked: Settings.oledOption(root.screenName, "pixelShift")
                onToggled: Settings.setOledOption(root.screenName, "pixelShift", !checked)
            }
            SwitchRow {
                icon: "󰸉"
                label: I18n.t("WALLPAPER_BLACK")
                enabled: root.black
                checked: Settings.oledOption(root.screenName, "blackWallpaper")
                onToggled: Settings.setOledOption(root.screenName, "blackWallpaper", !checked)
            }
        }
    }

    Component {
        id: pageTablet
        Column {
            width: root.width
            spacing: 10

            PageHint {
                text: Tablet.switchStatus === "ok"
                      ? (Tablet.folded ? I18n.t("CALIB_FOLDED_TABLET_MODE") : I18n.t("CALIB_UNFOLDED_PC_MODE"))
                      : Tablet.switchStatus === "noaccess"
                      ? I18n.t("ERR_FOLD_RULE_PENDING")
                      : I18n.t("ERR_FOLD_DETECT_UNAVAILABLE")
            }

            Section { text: I18n.t("MODE") }
            Segmented {
                width: root.width
                readonly property var modes: ["auto", "tablette", "pc"]
                options: [
                    { icon: "󰁨", label: I18n.t("AUTO") },
                    { icon: "󰓶", label: I18n.t("TABLET") },
                    { icon: "󰌢", label: "PC" }
                ]
                currentIndex: Math.max(0, modes.indexOf(root.s.tabletMode))
                onSelected: i => root.s.tabletMode = modes[i]
            }

            Section { text: I18n.t("AUTO_ROTATION") }
            Segmented {
                width: root.width
                readonly property var modes: ["tablette", "toujours", "jamais"]
                options: [
                    { icon: "󰓶", label: I18n.t("IN_TABLET_MODE") },
                    { icon: "󰑵", label: I18n.t("ALWAYS") },
                    { icon: "󰑸", label: I18n.t("NEVER") }
                ]
                currentIndex: Math.max(0, modes.indexOf(root.s.autoRotate))
                onSelected: i => root.s.autoRotate = modes[i]
            }
            PageHint {
                visible: !Tablet.hasAccel
                text: I18n.t("ERR_NO_ACCELEROMETER_ROTATION")
            }
            SwitchRow {
                icon: "󰕰"
                label: I18n.t("KEEP_WIN_LAYOUT")
                hint: I18n.t("KEEP_WIN_LAYOUT_HINT")
                checked: root.s.tabletKeepLayout
                onToggled: root.s.tabletKeepLayout = !root.s.tabletKeepLayout
            }

            // Assistant d'étalonnage : apprend la position du capteur et le bon sens de rotation
            MouseArea {
                id: calibBtn
                visible: Tablet.hasAccel
                width: root.width
                height: 54
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: { ShellState.closeAll(); ShellState.calibrationOpen = true; }

                Rectangle {
                    anchors.fill: parent
                    radius: Theme.radius
                    color: calibBtn.containsMouse ? Theme.accentSoftOn(QsWindow.window?.screen?.name ?? "") : Theme.surface
                    border.width: 1
                    border.color: calibBtn.containsMouse ? Theme.accentLineOn(QsWindow.window?.screen?.name ?? "") : Theme.border
                    scale: calibBtn.pressed ? 0.97 : 1
                    Behavior on color { ColorAnimation { duration: Animations.med } }
                    Behavior on scale {
                        enabled: Animations.animOn
                        SpringAnimation { spring: 5 * Animations.sk; damping: Math.min(1, 0.28 * Animations.dk) }
                    }
                }
                Row {
                    anchors.left: parent.left
                    anchors.leftMargin: 14
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 12
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: "󰑓"
                        color: Theme.accentOn(QsWindow.window?.screen?.name ?? "")
                        font.family: Theme.iconFont
                        font.pixelSize: 18
                    }
                    Column {
                        anchors.verticalCenter: parent.verticalCenter
                        Text {
                            text: I18n.t("CALIB_ROTATION")
                            color: Theme.fg
                            font.family: Theme.font
                            font.pixelSize: Theme.fontSize
                            font.weight: Font.Medium
                        }
                        Text {
                            text: Tablet.calibrated ? I18n.t("CALIBRATED_SENSOR_PREFIX") + Tablet.accelName : I18n.t("NOT_CALIBRATED_SENSOR_PREFIX") + Tablet.accelName
                            color: Theme.fgDim
                            font.family: Theme.font
                            font.pixelSize: Theme.fontSize - 3
                        }
                    }
                }
            }

            Section { text: I18n.t("BEHAVIOR") }
            SwitchRow {
                icon: "󰆽"
                label: I18n.t("UI_BIGGER_TOUCH")
                hint: I18n.t("TABLET_BIGGER_UI_HINT")
                checked: root.s.tabletUi
                onToggled: root.s.tabletUi = !root.s.tabletUi
            }
            SwitchRow {
                icon: "󰌌"
                label: I18n.t("KBD_ONSCREEN_AUTO")
                hint: I18n.t("KBD_AUTO_OPEN_HINT")
                checked: root.s.oskAuto
                onToggled: root.s.oskAuto = !root.s.oskAuto
            }
            SwitchRow {
                icon: "󰟸"
                label: I18n.t("DISABLE_KBD_TOUCHPAD")
                hint: I18n.t("DISABLE_KBD_TOUCHPAD_HINT")
                checked: root.s.tabletDisableInputs
                onToggled: root.s.tabletDisableInputs = !root.s.tabletDisableInputs
            }
        }
    }

    // --- Actions -----------------------------------------------------------
    // Ouvre le centre de contrôle complet sur la catégorie affichée
    MouseArea {
        id: allSettings
        visible: root.fixedTab === ""
        width: root.width
        height: 42
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: ShellState.openControl(({ apparence: "apparence",
                                            barre: "barre", oled: "ecran", tablette: "tablette" })[root.tabs[root.tabIndex].id] ?? "apparence")
        Rectangle {
            anchors.fill: parent
            radius: Theme.radius
            color: Theme.accentSoftOn(QsWindow.window?.screen?.name ?? "")
            border.width: 1
            border.color: Theme.accentLineOn(QsWindow.window?.screen?.name ?? "")
            opacity: allSettings.containsMouse ? 1 : 0.85
            scale: allSettings.pressed ? 0.96 : 1
            Behavior on scale {
                enabled: Animations.animOn
                SpringAnimation { spring: 5 * Animations.sk; damping: Math.min(1, 0.28 * Animations.dk) }
            }
        }
        Text {
            anchors.centerIn: parent
            text: "󰒓  " + I18n.t("ALL_PC_SETTINGS")
            color: Theme.fg
            font.family: Theme.font
            font.pixelSize: Theme.fontSize - 1
            font.weight: Font.DemiBold
        }
    }

    Row {
        visible: root.fixedTab === ""
        width: root.width
        spacing: 8
        topPadding: 6

        Repeater {
            model: [
                { icon: "󰸉", label: I18n.t("WALLPAPER"), run: () => WallpaperState.random() },
                { icon: "󰑓", label: I18n.t("RESET"), run: () => Settings.reset() }
            ]
            delegate: MouseArea {
                id: act
                required property var modelData
                width: (root.width - 8) / 2
                height: 40
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: modelData.run()

                Rectangle {
                    anchors.fill: parent
                    radius: Theme.radius
                    color: act.containsMouse ? Theme.surfaceHi : Theme.surface
                    border.width: 1
                    border.color: act.containsMouse ? Theme.borderHi : Theme.border
                    scale: act.pressed ? 0.95 : 1
                    Behavior on color { ColorAnimation { duration: Animations.med } }
                    Behavior on scale {
                        enabled: Animations.animOn
                        SpringAnimation { spring: 5 * Animations.sk; damping: Math.min(1, 0.28 * Animations.dk) }
                    }
                }
                Text {
                    anchors.centerIn: parent
                    text: act.modelData.icon + "  " + act.modelData.label
                    color: Theme.fg
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSize - 1
                }
            }
        }
    }
}
