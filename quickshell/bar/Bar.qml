import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import QtQuick
import qs
import qs.services

// The static strip across the top. The island lives in its own window
// (island/IslandWindow.qml) so its animation only repaints that small window.
PanelWindow {
    id: bar

    property var island
    // Which pill's panel is open ("batteries", "audio", "power"); one at a time
    property string popup: ""
    function toggle(name) { popup = popup === name ? "" : name; }
    function close(name) { if (popup === name) popup = ""; }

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
        id: workspaces
        // Clear of the island in the middle
        maxWidth: bar.width * 0.28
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

        Batteries {
            id: batteries
            barWindow: bar
        }
        Volume {
            id: volume
            barWindow: bar
        }
        Power {
            id: power
            barWindow: bar
        }
    }

    // For scripted checks: `qs ipc call bar state`
    IpcHandler {
        target: "bar"
        function state(): string {
            return JSON.stringify({
                popup: bar.popup, testMode: TestMode.on,
                windows: workspaces.state(),
                audio: volume.state(),
                power: power.state(),
                batteries: batteries.state()
            });
        }
        function close(): void { bar.popup = ""; }
    }
}
