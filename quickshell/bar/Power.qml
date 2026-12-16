import Quickshell
import QtQuick
import qs
import qs.components
import qs.services

// Lock, hibernate and shut down. The last two ask for a second click.
Pill {
    id: power
    required property var barWindow
    property string armed: ""
    // In test mode nothing runs; the last action asked for is kept here instead
    property string ran: ""

    active: barWindow.popup === "power"
    onActiveChanged: {
        armed = "";
        if (active) ran = "";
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

    Icon { text: "\uf011" }

    // Hover lifts the row and lights the icon (the warning colour for the ones that
    // ask twice); pressing sinks it; armed fills it with the warning colour.
    component Action: Rectangle {
        id: action
        property string name
        property string glyph
        property string label
        property string confirmLabel
        property var command
        readonly property bool armed: power.armed === name
        readonly property bool drastic: confirmLabel !== ""
        readonly property bool hot: area.containsMouse

        width: 200
        height: 28
        radius: 10
        color: armed ? Theme.alert : area.pressed ? Theme.dim : hot ? Theme.surfaceHi : "transparent"
        Behavior on color { Feedback {} }

        Icon {
            id: icon
            x: 10
            anchors.verticalCenter: parent.verticalCenter
            width: 16
            horizontalAlignment: Text.AlignHCenter
            text: action.glyph
            color: action.armed ? Theme.bg : !action.hot ? Theme.muted : action.drastic ? Theme.alert : Theme.accent
            Behavior on color { Feedback {} }
        }
        Text {
            anchors.left: icon.right
            anchors.leftMargin: 12
            anchors.verticalCenter: parent.verticalCenter
            text: action.armed ? action.confirmLabel : action.label
            color: action.armed ? Theme.bg : action.hot ? Theme.text : Theme.muted
            Behavior on color { Feedback {} }
            font.family: Theme.sans
            font.pixelSize: 13
            font.bold: action.armed
        }
        MouseArea {
            id: area
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: power.act(action.name, action.command, action.drastic)
        }
    }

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
        face: Component { Icon { text: "\uf011" } }
        padding: 6
        topPadding: 0
        barWindow: power.barWindow
        open: power.active
        onDismissed: power.barWindow.close("power")

        Column {
            spacing: 2

            Action {
                id: lock
                // Beside the face, which keeps the top right corner
                width: 200 - power.width - 6
                name: "lock"
                glyph: ""
                label: "Lock"
                command: ["loginctl", "lock-session"]
            }
            Action {
                id: hibernate
                name: "hibernate"
                glyph: ""
                label: "Hibernate"
                confirmLabel: "Click again to hibernate"
                command: ["systemctl", "hibernate"]
            }
            Action {
                id: shutdown
                name: "shutdown"
                glyph: ""
                label: "Shut down"
                confirmLabel: "Click again to shut down"
                command: ["systemctl", "poweroff"]
            }
        }
    }
}
