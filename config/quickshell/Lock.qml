import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Pam

// Écran de verrouillage (protocole ext-session-lock) avec authentification PAM,
// assorti à l'écran de connexion (même carte, même verre, mêmes gestes).
Scope {
    id: root

    property string password: ""
    property string status: ""
    property bool showPassword: false
    property bool switchAsk: false
    property real shakeX: 0
    readonly property bool busy: pam.active
    readonly property string user: Quickshell.env("USER") ?? ""

    function tryUnlock(): void {
        if (password === "" || pam.active) return;
        status = "";
        pam.start();
    }

    // ---- The face and the finger, next to the password (Settings → Face & fingerprint)
    readonly property bool locked: ShellState.locked
    property double lockedAt: 0
    property double lookedAt: 0
    property int strangers: 0            // someone else's face was seen: after a few times, only the password is left
    readonly property bool looking: eyes.running
    property string faceStatus: ""

    // Still locked after a reload of the interface
    Component.onCompleted: if (locked) { lockedAt = lookedAt = Date.now(); fingerAgain.restart(); }
    Connections {
        target: Biometrics
        function onFingerReadyChanged() { if (Biometrics.fingerReady) fingerAgain.restart(); }
    }

    onLockedChanged: {
        eyes.running = false;
        if (finger.active) finger.abort();
        strangers = 0;
        faceStatus = "";
        fingerErrors = 0;
        switchAsk = false;
        lockedAt = lookedAt = Date.now();
        if (locked && Biometrics.fingerReady) finger.start();
        if (!locked) password = "";
    }

    // Someone is there: a key, the pointer, a finger on the screen, or the PC waking up. Not right after locking, the
    // owner is still in front of the camera.
    function someone(): void {
        const now = Date.now();
        if (!locked || !Biometrics.faceReady || eyes.running || strangers >= 5) return;
        if (now - lockedAt < 3000 || now - lookedAt < 1500) return;
        faceStatus = "";
        eyes.running = true;
    }
    Process {
        id: eyes
        command: [Biometrics.bin + "qs-face", "verify", "5"]
        onExited: code => {
            root.lookedAt = Date.now();
            if (!root.locked) return;
            if (code === 0) { ShellState.locked = false; return; }
            if (code !== 1) return;
            root.strangers++;
            root.faceStatus = I18n.t(root.strangers >= 5 ? "ERR_FACE_BLOCKED" : "ERR_FACE_UNKNOWN");
        }
    }
    // The clock jumps when the PC was asleep
    Timer {
        property double last: 0
        interval: 1000
        repeat: true
        running: root.locked && Biometrics.faceReady
        onRunningChanged: last = Date.now()
        onTriggered: {
            const now = Date.now();
            if (now - last > 5000) awake.restart();
            last = now;
        }
    }
    Timer { id: awake; interval: 800; onTriggered: root.someone() }

    property int fingerErrors: 0
    PamContext {
        id: finger
        configDirectory: Quickshell.shellPath("pam")
        config: "fingerprint.conf"
        onCompleted: result => {
            if (!root.locked) return;
            if (result === PamResult.Success) { ShellState.locked = false; return; }
            // Three wrong fingers count for one here; nobody touching the reader does not count
            if (result === PamResult.MaxTries || result === PamResult.Failed) root.fingerErrors++;
            if (root.fingerErrors < 2) fingerAgain.restart();
        }
        onError: if (root.locked) root.fingerErrors++
    }
    Timer { id: fingerAgain; interval: 1000; onTriggered: if (root.locked && Biometrics.fingerReady && !finger.active) finger.start() }

    PamContext {
        id: pam
        configDirectory: Quickshell.shellPath("pam")
        config: "password.conf"

        onResponseRequiredChanged: {
            if (responseRequired) respond(root.password);
        }

        onCompleted: result => {
            if (result === PamResult.Success) {
                ShellState.locked = false;
                root.status = "";
            } else {
                root.status = I18n.t("ERR_PWD_WRONG");
                shakeAnim.restart();
            }
            root.password = "";
        }

        onError: () => {
            root.status = I18n.t("ERR_AUTH");
            root.password = "";
        }
    }

    SequentialAnimation {
        id: shakeAnim
        NumberAnimation { target: root; property: "shakeX"; to: -12; duration: 55 }
        NumberAnimation { target: root; property: "shakeX"; to: 11; duration: 55 }
        NumberAnimation { target: root; property: "shakeX"; to: -8; duration: 55 }
        NumberAnimation { target: root; property: "shakeX"; to: 6; duration: 55 }
        NumberAnimation { target: root; property: "shakeX"; to: -3; duration: 50 }
        NumberAnimation { target: root; property: "shakeX"; to: 0; duration: 50 }
    }

    WlSessionLock {
        locked: ShellState.locked

        WlSessionLockSurface {
            id: surface
            color: Theme.bg

            Image {
                id: bgImage
                anchors.fill: parent
                source: WallpaperState.path !== "" ? "file://" + WallpaperState.path : ""
                fillMode: Image.PreserveAspectCrop
                visible: false
                asynchronous: true
            }

            MultiEffect {
                anchors.fill: parent
                source: bgImage
                blurEnabled: true
                blur: 1.0
                blurMax: 64
                brightness: -0.25
            }
            // Tint: darkens the edges so the glass surfaces stay readable
            Rectangle {
                anchors.fill: parent
                visible: bgImage.status === Image.Ready
                gradient: Gradient {
                    GradientStop { position: 0.0; color: Qt.rgba(0.02, 0.025, 0.06, 0.34) }
                    GradientStop { position: 0.5; color: Qt.rgba(0.02, 0.025, 0.06, 0.12) }
                    GradientStop { position: 1.0; color: Qt.rgba(0.02, 0.025, 0.06, 0.5) }
                }
            }

            MouseArea {
                anchors.fill: parent
                hoverEnabled: true
                onPositionChanged: root.someone()
                onPressed: root.someone()
            }

            SystemClock {
                id: clock
                precision: SystemClock.Seconds
            }

            // Clock above the card, as on the login screen
            Column {
                anchors.horizontalCenter: parent.horizontalCenter
                y: Math.max(28, Math.round((surface.height - 620) * 0.5))
                spacing: 4

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: Qt.formatDateTime(clock.date, Settings.data.clock24h ? "HH:mm" : I18n.t("TIME_FORMAT_AP"))
                    color: Theme.fg
                    font.family: Theme.font
                    font.pixelSize: Math.round((surface.height < 700 ? 72 : 86) * Theme.ts)
                    font.bold: true
                }
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: clock.date.toLocaleString(Qt.locale(I18n.locale), "dddd d MMMM")
                    color: Theme.fgDim
                    font.family: Theme.font
                    font.pixelSize: Math.round(19 * Theme.ts)
                }
            }

            // Main card, like the login screen
            Glass {
                id: card
                anchors.centerIn: parent
                anchors.verticalCenterOffset: 64
                strong: true
                width: Math.min(surface.width - 60, Math.round(430 * Theme.ts))
                height: cardCol.implicitHeight + 60
                transform: Translate { x: root.shakeX }

                Column {
                    id: cardCol
                    x: 30
                    y: 30
                    width: parent.width - 60
                    spacing: 14

                    // Avatar with gradient ring
                    Item {
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: 84
                        height: 84

                        Rectangle {
                            anchors.centerIn: parent
                            width: 84
                            height: 84
                            radius: 42
                            color: "transparent"
                            border.width: 2
                            border.color: Theme.accentLine
                        }
                        Rectangle {
                            anchors.centerIn: parent
                            width: 72
                            height: 72
                            radius: 36
                            gradient: Gradient {
                                orientation: Gradient.Horizontal
                                GradientStop { position: 0; color: Theme.accent }
                                GradientStop { position: 1; color: Theme.accent2 }
                            }
                            Text {
                                anchors.centerIn: parent
                                text: (root.user.trim().charAt(0) || "?").toUpperCase()
                                color: Theme.accentInk
                                font.family: Theme.font
                                font.pixelSize: 32
                                font.bold: true
                            }
                        }
                    }

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: root.user !== "" ? root.user : I18n.t("USER_NAME")
                        color: Theme.fg
                        font.family: Theme.font
                        font.pixelSize: Math.round(22 * Theme.ts)
                        font.weight: Font.DemiBold
                    }

                    // Password field
                    Rectangle {
                        id: passBox
                        width: parent.width
                        height: Math.round(54 * Theme.ts)
                        radius: height / 2
                        color: Theme.oled ? "#0b0b12" : Qt.rgba(1, 1, 1, 0.06)
                        border.width: field.activeFocus ? 2 : 1
                        border.color: root.status !== "" ? Theme.bad : field.activeFocus ? Theme.accent : Theme.border
                        Behavior on border.color { ColorAnimation { duration: Animations.fast } }

                        readonly property int maskFontSize: Math.round(20 * Theme.ts)
                        readonly property real maskLetterSpacing: Math.round(20 * Theme.ts * 0.32)
                        readonly property int maskCursor: Math.max(0, Math.min(field.cursorPosition, field.text.length))
                        readonly property string maskChars: root.showPassword ? "" : PasswordMask.mask(field.text)
                        readonly property string maskPrefix: root.showPassword
                            ? "" : PasswordMask.mask(field.text.slice(0, maskCursor))
                        // Follow the hidden TextInput's own horizontal scroll so shapes stay aligned with the caret.
                        readonly property real maskScroll: root.showPassword ? 0
                            : Math.max(0, lockMaskMetrics.advanceWidth + maskLetterSpacing * maskCursor
                                - field.cursorRectangle.x)

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.left: parent.left
                            anchors.leftMargin: 18
                            text: "󰌾"
                            color: field.activeFocus ? Theme.accent : Theme.fgDim
                            font.family: Theme.iconFont
                            font.pixelSize: 18
                        }
                        TextMetrics {
                            id: lockMaskMetrics
                            font.family: Theme.iconFont
                            font.pixelSize: passBox.maskFontSize
                            text: passBox.maskPrefix
                        }
                        Item {
                            x: field.x
                            y: field.y
                            width: field.width
                            height: field.height
                            clip: true
                            visible: !root.showPassword && field.text !== ""
                            Text {
                                id: fieldMask
                                x: -passBox.maskScroll
                                height: parent.height
                                text: passBox.maskChars
                                verticalAlignment: Text.AlignVCenter
                                color: Theme.fg
                                font.family: Theme.iconFont
                                font.pixelSize: passBox.maskFontSize
                                font.letterSpacing: passBox.maskLetterSpacing
                            }
                        }
                        TextInput {
                            id: field
                            anchors.fill: parent
                            anchors.leftMargin: 48
                            anchors.rightMargin: 48
                            verticalAlignment: TextInput.AlignVCenter
                            echoMode: TextInput.Normal
                            color: root.showPassword ? Theme.fg : "transparent"
                            selectionColor: Theme.accentLine
                            selectedTextColor: root.showPassword ? Theme.fg : "transparent"
                            inputMethodHints: root.showPassword ? Qt.ImhNone
                                : (Qt.ImhHiddenText | Qt.ImhNoPredictiveText | Qt.ImhSensitiveData)
                            font.family: root.showPassword ? Theme.font : Theme.iconFont
                            font.pixelSize: Math.round((root.showPassword ? 17 : 20) * Theme.ts)
                            font.letterSpacing: root.showPassword ? 0 : passBox.maskLetterSpacing
                            clip: true
                            cursorDelegate: Rectangle {
                                width: 2
                                height: Math.max(14, Math.round(field.font.pixelSize * 1.2))
                                color: Theme.accent
                                visible: field.activeFocus
                            }
                            focus: true
                            enabled: !root.busy
                            text: root.password
                            onTextChanged: root.password = text
                            onAccepted: root.tryUnlock()
                            Keys.onPressed: event => { root.someone(); event.accepted = false; }
                            Component.onCompleted: forceActiveFocus()
                        }
                        Text {
                            anchors.centerIn: parent
                            visible: field.text === ""
                            text: root.busy ? I18n.t("CHECKING") : I18n.t("PWD")
                            color: Theme.fgDim
                            font.family: Theme.font
                            font.pixelSize: Math.round(16 * Theme.ts)
                        }
                        // Show / hide password
                        MouseArea {
                            id: eyeArea
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.right: parent.right
                            anchors.rightMargin: 10
                            width: 36
                            height: 36
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: { root.showPassword = !root.showPassword; field.forceActiveFocus(); }
                            Rectangle {
                                anchors.fill: parent
                                radius: 18
                                color: eyeArea.containsMouse ? Theme.surfaceHi : "transparent"
                            }
                            Text {
                                anchors.centerIn: parent
                                text: root.showPassword ? "󰈉" : "󰈈"
                                color: eyeArea.containsMouse ? Theme.fg : Theme.fgDim
                                font.family: Theme.iconFont
                                font.pixelSize: 16
                            }
                        }
                    }

                    // Status line, fixed height so the card does not jump
                    Item {
                        width: parent.width
                        height: Math.round(20 * Theme.ts)
                        Text {
                            anchors.centerIn: parent
                            width: parent.width
                            horizontalAlignment: Text.AlignHCenter
                            elide: Text.ElideRight
                            text: root.status
                            color: Theme.bad
                            font.family: Theme.font
                            font.pixelSize: Math.round(Theme.fontSize * Theme.ts)
                            opacity: root.status !== "" ? 1 : 0
                        }
                    }

                    // What can open the screen besides the password
                    Row {
                        anchors.horizontalCenter: parent.horizontalCenter
                        visible: Biometrics.faceReady || Biometrics.fingerReady
                        spacing: 10
                        Text {
                            visible: Biometrics.faceReady
                            anchors.verticalCenter: parent.verticalCenter
                            text: "󰄀"
                            color: root.looking ? Theme.accent : Theme.fgDim
                            font.family: Theme.iconFont
                            font.pixelSize: 20
                            SequentialAnimation on opacity {
                                running: root.looking
                                loops: Animation.Infinite
                                alwaysRunToEnd: true
                                NumberAnimation { to: 0.35; duration: 500 }
                                NumberAnimation { to: 1; duration: 500 }
                            }
                        }
                        Text {
                            visible: Biometrics.fingerReady && root.fingerErrors < 2
                            anchors.verticalCenter: parent.verticalCenter
                            text: "󰈷"
                            color: Theme.fgDim
                            font.family: Theme.iconFont
                            font.pixelSize: 20
                        }
                        Text {
                            visible: text !== ""
                            anchors.verticalCenter: parent.verticalCenter
                            text: root.looking ? I18n.t("FACE_LOOKING") : root.faceStatus
                            color: root.looking ? Theme.fgDim : Theme.warn
                            font.family: Theme.font
                            font.pixelSize: Theme.fontSize
                        }
                    }

                    // Unlock button, like the sign-in button of the login screen
                    Rectangle {
                        id: loginBtn
                        width: parent.width
                        height: Math.round(52 * Theme.ts)
                        radius: height / 2
                        opacity: root.busy ? 0.82 : 1
                        scale: loginArea.pressed ? 0.97 : loginArea.containsMouse ? 1.02 : 1
                        Behavior on scale {
                            enabled: Animations.animOn
                            SpringAnimation { spring: 4.5 * Animations.sk; damping: Math.min(1, 0.28 * Animations.dk) }
                        }
                        gradient: Gradient {
                            orientation: Gradient.Horizontal
                            GradientStop { position: 0; color: Theme.accent }
                            GradientStop { position: 1; color: Theme.accent2 }
                        }
                        MouseArea {
                            id: loginArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            enabled: !root.busy
                            onClicked: root.tryUnlock()
                        }
                        Text {
                            anchors.centerIn: parent
                            text: root.busy ? I18n.t("CHECKING") : I18n.t("UNLOCK")
                            color: Theme.accentInk
                            font.family: Theme.font
                            font.pixelSize: Math.round((Theme.fontSize + 2) * Theme.ts)
                            font.weight: Font.DemiBold
                        }
                    }

                    // A password typed with another layout is a wrong one
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        visible: Layouts.several
                        text: "󰌌  " + Layouts.nameOf(Layouts.current)
                        color: Theme.fgDim
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSize
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Layouts.next() }
                    }

                    // Another account: ends this session and goes back to the login screen
                    MouseArea {
                        id: otherArea
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: otherRow.implicitWidth + 12
                        height: 30
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.switchAsk = true
                        Row {
                            id: otherRow
                            anchors.centerIn: parent
                            spacing: 6
                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: "󰀄"
                                color: otherArea.containsMouse ? Theme.accent : Theme.fgDim
                                font.family: Theme.iconFont
                                font.pixelSize: 13
                            }
                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: I18n.t("SWITCH_ACCOUNT")
                                color: otherArea.containsMouse ? Theme.accent : Theme.fgDim
                                font.family: Theme.font
                                font.pixelSize: Theme.fontSize - 1
                            }
                        }
                    }
                }
            }

            // Mode tablette : clavier tactile qui écrit directement dans le champ
            Glass {
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 24
                visible: Tablet.active && Settings.data.oskAuto && !root.switchAsk
                strong: true
                width: Math.min(surface.width - 40, 900)
                height: lockKb.implicitHeight + 24

                Keyboard {
                    id: lockKb
                    anchors.fill: parent
                    anchors.margins: 12
                    showFunctionRow: false
                    showHide: false
                    onTextKey: text => {
                        if (!root.busy) field.insert(field.cursorPosition, text);
                    }
                    onSpecialKey: keysym => {
                        if (keysym === "BackSpace" && field.cursorPosition > 0)
                            field.remove(field.cursorPosition - 1, field.cursorPosition);
                        else if (keysym === "Return")
                            root.tryUnlock();
                    }
                }
            }

            // Confirmation for another account
            Rectangle {
                visible: root.switchAsk
                anchors.fill: parent
                color: Qt.rgba(0, 0, 0, 0.45)
                MouseArea { anchors.fill: parent; onClicked: root.switchAsk = false }

                Glass {
                    anchors.centerIn: parent
                    strong: true
                    width: Math.min(surface.width - 60, 430)
                    height: askCol.implicitHeight + 44
                    MouseArea { anchors.fill: parent }
                    Column {
                        id: askCol
                        x: 22
                        y: 22
                        width: parent.width - 44
                        spacing: 12
                        Text {
                            width: parent.width
                            horizontalAlignment: Text.AlignHCenter
                            text: I18n.t("SWITCH_ACCOUNT_ASK")
                            color: Theme.fg
                            font.family: Theme.font
                            font.pixelSize: Theme.fontSize + 2
                            font.weight: Font.DemiBold
                            wrapMode: Text.Wrap
                        }
                        Text {
                            width: parent.width
                            horizontalAlignment: Text.AlignHCenter
                            text: I18n.t("LOGOUT_HINT")
                            color: Theme.fgDim
                            font.family: Theme.font
                            font.pixelSize: Theme.fontSize - 1
                            wrapMode: Text.Wrap
                        }
                        Row {
                            anchors.horizontalCenter: parent.horizontalCenter
                            spacing: 10
                            CcButton { text: I18n.t("CANCEL"); onClicked: root.switchAsk = false }
                            CcButton {
                                text: I18n.t("SWITCH_ACCOUNT")
                                primary: true
                                danger: true
                                onClicked: Quickshell.execDetached(["hyprctl", "dispatch", "hl.dsp.exit()"])
                            }
                        }
                    }
                }
            }
        }
    }
}
