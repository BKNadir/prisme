import QtQuick

// Album cover that retries when the player announces the art before writing the file (High Tide does this),
// or when a remote cover arrives late. Without a cover the caller shows its own music note.
Image {
    id: root

    property string artSource: ""
    property bool reloading: false
    property int retries: 0

    source: artSource
    cache: false
    asynchronous: true
    smooth: true
    mipmap: true

    onArtSourceChanged: if (!reloading) { retries = 0; retry.stop(); soon.stop(); }
    onStatusChanged: {
        if (status === Image.Error && artSource !== "" && retries < 24) retry.restart();
        else if (status === Image.Ready) retry.stop();
    }

    Timer {
        id: retry
        interval: 250
        repeat: true
        onTriggered: {
            if (root.retries >= 24) { stop(); return; }
            root.retries++;
            root.reloading = true;
            root.source = ""
            soon.restart();
        }
    }
    Timer {
        id: soon
        interval: 60
        onTriggered: {
            root.source = Qt.binding(() => root.artSource);
            root.reloading = false;
        }
    }
}
