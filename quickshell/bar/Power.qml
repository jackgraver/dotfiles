import Quickshell
import Quickshell.Io
import QtQuick
import qs
import qs.components
import qs.services

// Who's signed in and for how long, and three big tiles: lock, hibernate and shut
// down. The last two ask for a second click; the tile counts down the time left.
Pill {
    id: power
    required property var barWindow
    property string armed: ""
    // In test mode nothing runs; the last action asked for is kept here instead
    property string ran: ""
    property string uptime: ""

    active: barWindow.popup === "power"
    onActiveChanged: {
        armed = "";
        if (active) {
            ran = "";
            uptimeProc.running = true;
        }
    }
    onClicked: m => { if (m.button === Qt.LeftButton) barWindow.toggle("power"); }

    function act(name, cmd, confirm) {
        if (confirm && armed !== name) {
            armed = name;
            disarm.restart();
            return;
        }
        armed = "";
        barWindow.close("power");
        if (TestMode.on) ran = name;
        else Quickshell.execDetached(cmd);
    }

    Timer {
        id: disarm
        interval: Motion.confirmWindow
        onTriggered: power.armed = ""
    }

    Process {
        id: uptimeProc
        command: ["cat", "/proc/uptime"]
        stdout: StdioCollector {
            onStreamFinished: {
                const s = Math.floor(parseFloat(text));
                const d = Math.floor(s / 86400), h = Math.floor(s / 3600) % 24, m = Math.floor(s / 60) % 60;
                power.uptime = "up " + (d > 0 ? d + "d " + h + "h" : h > 0 ? h + "h " + m + "m" : m + "m");
            }
        }
    }

    Icon { text: "" }

    readonly property alias popup: panel
    function state() {
        return Object.assign(panel.state(), {
            armed: armed, ran: ran,
            actions: { lock: panel.boxOf(lock), hibernate: panel.boxOf(hibernate), shutdown: panel.boxOf(shutdown) }
        });
    }
    BarPanel {
        id: panel
        pill: power
        face: Component { Icon { text: "" } }
        barWindow: power.barWindow
        open: power.active
        onDismissed: power.barWindow.close("power")

        Row {
            spacing: 12
            height: 44

            Orb {
                anchors.verticalCenter: parent.verticalCenter
                width: 36
                height: 36
            }
            Column {
                anchors.verticalCenter: parent.verticalCenter
                Text {
                    text: {
                        const u = Quickshell.env("USER") ?? "";
                        return u.charAt(0).toUpperCase() + u.slice(1);
                    }
                    color: Theme.text
                    font.family: Theme.sans
                    font.pixelSize: 14
                    font.bold: true
                }
                Text {
                    text: power.uptime
                    color: Theme.muted
                    font.family: Theme.sans
                    font.pixelSize: 11
                }
            }
        }

        Row {
            spacing: 8

            PowerTile {
                id: lock
                armed: power.armed === name
                onClicked: power.act(name, command, drastic)
                name: "lock"
                glyph: ""
                label: "Lock"
                command: ["loginctl", "lock-session"]
            }
            PowerTile {
                id: hibernate
                armed: power.armed === name
                onClicked: power.act(name, command, drastic)
                name: "hibernate"
                glyph: ""
                label: "Hibernate"
                drastic: true
                command: ["systemctl", "hibernate"]
            }
            PowerTile {
                id: shutdown
                armed: power.armed === name
                onClicked: power.act(name, command, drastic)
                name: "shutdown"
                glyph: ""
                label: "Shut down"
                drastic: true
                command: ["systemctl", "poweroff"]
            }
        }
    }
}
