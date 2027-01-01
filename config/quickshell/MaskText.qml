import QtQuick
import Quickshell

// Masked password shapes: one rounded icon per character, popping in and out with a
// small scale animation. Scrolls horizontally to follow the hidden TextInput's caret.
Item {
    id: root
    property string sourceText: ""
    property int cursorPosition: 0
    property real cursorX: 0
    property int fontPixelSize: Theme.fontSize + 2
    property real letterSpacing: 0
    property color color: Theme.fg
    readonly property int cursorCount: Math.max(0, Math.min(cursorPosition, sourceText.length))
    readonly property string prefix: PasswordMask.mask(sourceText.slice(0, cursorCount))
    readonly property real scrollX: Math.max(0, prefixMetrics.advanceWidth
        + letterSpacing * cursorCount - cursorX)

    property var advances: []

    TextMetrics {
        id: prefixMetrics
        font.family: Theme.iconFont
        font.pixelSize: root.fontPixelSize
        text: root.prefix
    }
    TextMetrics {
        id: glyphMetrics
        font.family: Theme.iconFont
        font.pixelSize: root.fontPixelSize
    }
    ListModel { id: glyphs }

    onSourceTextChanged: sync()
    onFontPixelSizeChanged: measure()
    Component.onCompleted: { measure(); sync(); }

    // Advance width of each icon (a Text's implicitWidth includes its visual overhang,
    // which would add a gap between icons and shift the caret).
    function measure(): void {
        const a = [];
        for (let i = 0; i < PasswordMask.shapes.length; i++) {
            glyphMetrics.text = PasswordMask.shapes[i];
            a.push(glyphMetrics.advanceWidth);
        }
        root.advances = a;
    }

    // Keep existing icons when the text changes so only the new or deleted ones animate.
    function shapeAt(i): string {
        return PasswordMask.shapes[i % PasswordMask.shapes.length];
    }
    function sync(): void {
        const text = root.sourceText;
        const n = text.length;
        const old = glyphs.count;
        let p = 0;
        while (p < old && p < n && glyphs.get(p).ch === text[p]) p++;
        let s = 0;
        while (s < old - p && s < n - p && glyphs.get(old - 1 - s).ch === text[n - 1 - s]) s++;
        const drop = old - s - p;
        if (drop > 0) glyphs.remove(p, drop);
        for (let i = p; i < n - s; i++)
            glyphs.insert(i, { ch: text[i], shape: shapeAt(i) });
        // Surviving icons after an insertion or deletion move to a new position.
        for (let i = p; i < glyphs.count; i++) {
            const want = shapeAt(i);
            if (glyphs.get(i).shape !== want) glyphs.setProperty(i, "shape", want);
        }
    }

    ListView {
        id: list
        anchors.fill: parent
        orientation: ListView.Horizontal
        spacing: root.letterSpacing
        interactive: false
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        contentX: root.scrollX
        model: glyphs
        add: Transition {
            NumberAnimation {
                property: "scale"; from: 0.2; to: 1
                duration: Math.round(170 * Animations.tk)
                easing.type: Easing.OutBack; easing.overshoot: 2.4
            }
            NumberAnimation {
                property: "opacity"; from: 0; to: 1
                duration: Math.round(110 * Animations.tk)
            }
        }
        remove: Transition {
            NumberAnimation {
                property: "scale"; to: 0
                duration: Math.round(150 * Animations.tk)
                easing.type: Easing.InBack; easing.overshoot: 2.0
            }
            NumberAnimation {
                property: "opacity"; to: 0
                duration: Math.round(150 * Animations.tk)
            }
        }
        displaced: Transition {
            NumberAnimation { property: "x"; duration: Animations.fast; easing.type: Easing.OutCubic }
        }
        delegate: Text {
            width: root.advances.length > 0 ? root.advances[index % root.advances.length] : 0
            height: list.height
            text: shape
            verticalAlignment: Text.AlignVCenter
            color: root.color
            font.family: Theme.iconFont
            font.pixelSize: root.fontPixelSize
            transformOrigin: Item.Center
        }
    }
}
