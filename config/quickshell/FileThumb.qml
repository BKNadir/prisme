import QtQuick
import Quickshell

// Picture of a file: a thumbnail for images and videos when one can be made,
// the usual icon otherwise (folders, documents, formats nothing can read).
Item {
    id: root

    property var entry: null
    property bool large: false
    property real glyphSize: large ? 54 : 30

    readonly property string uri: entry ? (entry.target || entry.uri) : ""
    readonly property string mime: entry ? (entry.mime ?? "") : ""
    readonly property bool image: !!entry && !entry.isDir && mime.startsWith("image/")
    readonly property bool video: !!entry && !entry.isDir && mime.startsWith("video/")
    readonly property var peek: (image || video) ? PreviewCache.resultFor(entry, 1) : null
    readonly property string peekUrl: peek && peek.ok && peek.kind === "image" && peek.image ? PreviewCache.fileUrl(peek.image) : ""
    property bool tried: false
    // Common pictures are decoded by Qt itself; the others and videos go through qs-peek.
    readonly property bool direct: image && !tried && (entry?.size ?? 0) < 80e6
    readonly property string source: {
        if (!entry || entry.isDir) return "";
        if (direct) return uri;
        if (peekUrl !== "" && (!image || tried)) return peekUrl;
        return "";
    }

    onEntryChanged: {
        tried = false;
        if (video || (image && !direct)) PreviewCache.ask(entry, 1);
    }
    Component.onCompleted: if (video || (image && !direct)) PreviewCache.ask(entry, 1)

    Text {
        anchors.centerIn: parent
        visible: !picture.visible
        text: FileInfo.iconFor(root.entry)
        color: FileInfo.colorFor(root.entry)
        font.family: Theme.iconFont
        font.pixelSize: root.glyphSize
        horizontalAlignment: Text.AlignHCenter
    }
    Image {
        id: picture
        anchors.fill: parent
        anchors.margins: root.large ? 3 : 2
        source: root.source
        visible: root.source !== "" && status === Image.Ready
        asynchronous: true
        cache: true
        smooth: true
        sourceSize.width: 256
        sourceSize.height: 256
        fillMode: Image.PreserveAspectFit
        onStatusChanged: if (status === Image.Error && !root.tried) { root.tried = true; PreviewCache.ask(root.entry, 1); }
    }
    Rectangle {
        visible: picture.visible && root.video && root.width >= 36
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.rightMargin: root.large ? 6 : 3
        anchors.bottomMargin: root.large ? 6 : 3
        width: root.large ? 20 : 12
        height: root.large ? 15 : 9
        radius: root.large ? 4 : 2
        color: Qt.rgba(0, 0, 0, 0.62)
        Text {
            anchors.centerIn: parent
            text: "󰐊"
            color: "#ffffff"
            font.family: Theme.iconFont
            font.pixelSize: root.large ? 10 : 6
        }
    }
}
