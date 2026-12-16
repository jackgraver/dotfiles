pragma Singleton

import Quickshell
import Quickshell.Services.Notifications
import QtQuick

// The desktop's notification daemon. New ones pop up in the island (unless
// Do Not Disturb is on); all of them stay in the dashboard until dismissed.
Singleton {
    id: root

    property bool dnd: false
    readonly property var list: server.trackedNotifications.values
    readonly property int count: list.length

    signal arrived(Notification notification)

    function clearAll() {
        for (const n of list.slice()) n.dismiss();
    }

    // Icon for a notification: its own image, else the app's icon
    function iconFor(n) {
        if (!n) return "";
        if (n.image !== "") return n.image;
        const icon = n.appIcon;
        if (icon === "") return "";
        if (icon.startsWith("/") || icon.includes("://")) return icon;
        return Quickshell.iconPath(icon, true);
    }

    NotificationServer {
        id: server
        keepOnReload: true
        persistenceSupported: true
        bodySupported: true
        actionsSupported: true
        imageSupported: true

        onNotification: n => {
            n.tracked = true;
            // Ones kept from before a reload come back through here too: list them, don't pop them up again
            if (n.lastGeneration) return;
            if (!root.dnd || n.urgency === NotificationUrgency.Critical)
                root.arrived(n);
        }
    }
}
