pragma Singleton

import Quickshell
import Quickshell.Services.Notifications
import QtQuick

// The desktop's notification daemon. New ones pop up in the island (unless
// Do Not Disturb is on); all of them stay in the dashboard until dismissed.
Singleton {
    id: root

    property alias dnd: kept.dnd
    PersistentProperties {
        id: kept
        reloadableId: "notifs"
        property bool dnd: false
    }
    readonly property var list: server.trackedNotifications.values
    readonly property int count: list.length

    signal arrived(Notification notification)

    function clearAll() {
        for (const n of list.slice()) n.dismiss();
    }

    // Clicked: opened means seen, so it leaves the list too. True if that started an app.
    function open(n) {
        // Only the action meant for a click: the first of the others could be "Decline"
        const act = n.actions.find(a => a.identifier === "default");
        if (!act) {
            if (n.desktopEntry) Quickshell.execDetached(["gtk-launch", n.desktopEntry]);
            const started = n.desktopEntry !== "";
            n.dismiss();
            return started;
        }
        // Invoking it already dismisses it, unless the app marked it resident
        const resident = n.resident;
        act.invoke();
        if (resident) n.dismiss();
        return false;
    }

    // Icon for a notification: its own image, else the app's icon
    function iconFor(n) {
        if (!n) return "";
        // An icon name the theme doesn't have would load as a checkerboard
        const named = n.image.match(/^image:\/\/icon\/([^?]+)/);
        if (n.image !== "" && (!named || named[1].startsWith("/") || Quickshell.iconPath(named[1], true) !== "")) return n.image;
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
            // An app updating one it already sent doesn't come through here
            n.urgencyChanged.connect(() => { if (n.urgency === NotificationUrgency.Critical) root.arrived(n); });
            // Ones kept from before a reload come back through here too: list them, don't pop them up again
            if (n.lastGeneration) return;
            if (!root.dnd || n.urgency === NotificationUrgency.Critical)
                root.arrived(n);
            // Asked not to be kept, and nobody will see it
            else if (n.transient) n.expire();
        }
    }
}
