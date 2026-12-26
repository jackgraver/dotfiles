// Saves what the screen shows now as a PNG at $SCREEN_PNG, then quits
import Quickshell
import Quickshell.Wayland
import QtQuick

PanelWindow {
    anchors { bottom: true; left: true }
    implicitWidth: 1
    implicitHeight: 1
    exclusiveZone: 0
    color: "transparent"
    ScreencopyView {
        id: view
        width: 192
        height: 108
        captureSource: Quickshell.screens[0]
        onHasContentChanged: if (hasContent) grabToImage(shot => {
            shot.saveToFile(Quickshell.env("SCREEN_PNG"));
            Qt.quit();
        })
    }
}
