import Quickshell
import Quickshell.Wayland
import QtQuick

// The window is taller than the bar so the island has room to grow into a card;
// the mask makes everything outside the bar strip and the island click-through.
PanelWindow {
    id: bar

    anchors {
        top: true
        left: true
        right: true
    }
    implicitHeight: Theme.barHeight + Theme.cardRoom
    exclusiveZone: Theme.barHeight
    color: "transparent"
    WlrLayershell.namespace: "shell-bar"
    // Take the keyboard only while the dashboard is open (for Esc)
    WlrLayershell.keyboardFocus: island.dashOpen ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

    mask: Region {
        item: strip
        Region { item: island.shape }
    }

    Rectangle {
        id: strip
        anchors {
            top: parent.top
            left: parent.left
            right: parent.right
        }
        height: Theme.barHeight
        color: Theme.bg
    }

    Workspaces {
        anchors {
            left: strip.left
            leftMargin: 8
            verticalCenter: strip.verticalCenter
        }
    }

    Island {
        id: island
        barWindow: bar
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
    }

    Row {
        anchors {
            right: strip.right
            rightMargin: 8
            verticalCenter: strip.verticalCenter
        }
        spacing: 6

        Tray {
            barWindow: bar
            anchors.verticalCenter: parent.verticalCenter
        }
        Volume {}
        Bell {
            onClicked: m => { if (m.button !== Qt.RightButton) island.dashOpen = !island.dashOpen; }
        }
    }
}
