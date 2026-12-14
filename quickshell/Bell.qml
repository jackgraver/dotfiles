import QtQuick

// Notification count; click opens the dashboard (wired in Bar.qml), right click toggles Do Not Disturb.
Pill {
    id: bell

    onClicked: m => { if (m.button === Qt.RightButton) Notifs.dnd = !Notifs.dnd; }

    Icon {
        text: Notifs.dnd ? "" : ""
        color: Notifs.count > 0 ? Theme.accent : Theme.muted
    }
    Text {
        visible: Notifs.count > 0
        text: Notifs.count
        color: Theme.accent
        font.family: Theme.mono
        font.pixelSize: 12
        font.bold: true
    }
}
