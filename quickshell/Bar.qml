import Quickshell
import Quickshell.Wayland
import QtQuick

// The static strip across the top. The island lives in its own window
// (IslandWindow.qml) so its animation only repaints that small window.
PanelWindow {
    id: bar

    property var island

    anchors {
        top: true
        left: true
        right: true
    }
    implicitHeight: Theme.barHeight
    exclusiveZone: Theme.barHeight
    color: Theme.bg
    WlrLayershell.namespace: "shell-bar"

    Workspaces {
        anchors {
            left: parent.left
            leftMargin: 8
            verticalCenter: parent.verticalCenter
        }
    }

    Row {
        anchors {
            right: parent.right
            rightMargin: 8
            verticalCenter: parent.verticalCenter
        }
        spacing: 6

        Tray {
            barWindow: bar
            anchors.verticalCenter: parent.verticalCenter
        }
        Volume {}
        Bell {
            onClicked: m => {
                if (m.button !== Qt.RightButton && bar.island) bar.island.dashOpen = !bar.island.dashOpen;
            }
        }
    }
}
