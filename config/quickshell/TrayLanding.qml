import QtQuick
import Quickshell

// The place where the dragged tray icon would land (Tray.qml)
Rectangle {
    required property var tray
    property bool inDrawer: false
    visible: tray.dragActive && tray.dragToDrawer === inDrawer
    x: tray.dragTo * tray.step
    anchors.verticalCenter: parent.verticalCenter
    width: tray.cell
    height: tray.cell
    radius: height / 2
    color: Theme.accentSoftOn(QsWindow.window?.screen?.name ?? "")
    border.width: 1
    border.color: Theme.accentLineOn(QsWindow.window?.screen?.name ?? "")
    Behavior on x { enabled: tray.dragActive; NumberAnimation { duration: Animations.fast; easing.type: Easing.OutCubic } }
}
