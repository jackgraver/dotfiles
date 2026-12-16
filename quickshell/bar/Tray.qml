import Quickshell
import Quickshell.Services.SystemTray
import Quickshell.Widgets
import QtQuick

// App tray icons (Discord, etc.). Left click activates, right click opens the menu.
Row {
    id: tray
    property var barWindow
    spacing: 10

    Repeater {
        model: SystemTray.items

        Item {
            id: entry
            required property SystemTrayItem modelData
            width: 16
            height: 16

            IconImage {
                anchors.fill: parent
                source: entry.modelData.icon
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                acceptedButtons: Qt.LeftButton | Qt.RightButton
                onClicked: m => {
                    const item = entry.modelData;
                    if (m.button === Qt.LeftButton && !item.onlyMenu) {
                        item.activate();
                    } else if (item.hasMenu) {
                        const p = entry.mapToItem(null, 0, entry.height);
                        item.display(tray.barWindow, p.x, p.y + 10);
                    }
                }
            }
        }
    }
}
