import Quickshell
import Quickshell.Io
import QtQuick

// Notification bell backed by swaync. Click opens the panel, right click toggles Do Not Disturb.
Pill {
    id: bell
    property bool unread: false
    property bool dnd: false

    // swaync-client -swb prints one JSON line whenever its state changes
    Process {
        running: true
        command: ["swaync-client", "-swb"]
        stdout: SplitParser {
            onRead: line => {
                try {
                    const s = JSON.parse(line);
                    bell.dnd = String(s.alt).startsWith("dnd");
                    bell.unread = String(s.alt).endsWith("notification");
                } catch (e) {}
            }
        }
    }

    onClicked: m => Quickshell.execDetached(["swaync-client", m.button === Qt.RightButton ? "-d" : "-t", "-sw"])

    Icon {
        text: bell.dnd ? "" : ""
        color: bell.unread ? Theme.accent : Theme.muted
    }
}
