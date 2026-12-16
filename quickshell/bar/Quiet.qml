import QtQuick
import qs
import qs.components
import qs.services

// Shows only while Do Not Disturb is on; click to turn it off.
Pill {
    visible: Notifs.dnd
    onClicked: Notifs.dnd = false

    Icon {
        text: ""
        color: Theme.accent
    }
}
