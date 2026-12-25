import Quickshell.Services.Notifications
import Quickshell.Widgets
import QtQuick
import qs
import qs.components
import qs.services

// A notification that just arrived: the newest, until the line under it runs out.
// Click to open it.
Stage {
    id: card
    name: "notif"
    wanted: note !== null
    topGap: 2
    body: Math.max(78, noteText.implicitHeight + 28)
    height: body - 16

    property var note: null
    // Arrived while a tool was open: shown once it closes
    property var missed: null

    // What the card shows. Copied, as the notification is gone while its card fades out
    property var view: ({ app: "", summary: "", body: "", icon: "" })
    onNoteChanged: {
        if (note) view = { app: note.appName, summary: note.summary, body: note.body, icon: Notifs.iconFor(note) };
        else time.stop();
    }

    Connections {
        target: Notifs
        function onArrived(n) {
            // The dashboard lists them already
            if (card.isl.opened === "dash") return;
            if (card.isl.opened !== "") {
                card.missed = n;
                return;
            }
            if (card.note !== n && card.note?.transient) card.note.expire();
            card.note = n;
            card.isl.bump();
            time.start(n.urgency === NotificationUrgency.Critical ? Motion.criticalNoteShown : Motion.noteShown);
        }
    }
    Connections {
        target: card.isl
        function onOpenedChanged() {
            if (card.isl.opened !== "" || !card.missed) return;
            const n = Notifs.list.find(n => n === card.missed);
            card.missed = null;
            if (n) Notifs.arrived(n);
        }
    }
    Connections {
        target: card.note
        ignoreUnknownSignals: true
        function onClosed() { card.note = null; }
    }

    function drop() { note = null; }
    function click() {
        const n = note;
        note = null;
        if (n) Notifs.open(n);
        return true;
    }
    function dismiss() {
        const n = note;
        note = null;
        n?.dismiss();
    }

    ClippingRectangle {
        id: noteIcon
        width: 44
        height: 44
        anchors.verticalCenter: parent.verticalCenter
        anchors.verticalCenterOffset: -3
        radius: 12
        color: Theme.surfaceHi

        Image {
            id: noteImage
            anchors.fill: parent
            source: card.view.icon
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            visible: status === Image.Ready
        }
        Icon {
            anchors.centerIn: parent
            text: ""
            color: Theme.accent
            visible: noteImage.status === Image.Null || noteImage.status === Image.Error
        }
    }

    Column {
        id: noteText
        anchors {
            left: noteIcon.right
            leftMargin: 14
            right: parent.right
            rightMargin: 22
            verticalCenter: noteIcon.verticalCenter
        }
        spacing: 2

        Text {
            width: parent.width
            text: card.view.app.toUpperCase()
            textFormat: Text.PlainText
            color: Theme.accent
            font.family: Theme.sans
            font.pixelSize: 10
            font.bold: true
            font.letterSpacing: 0.8
            elide: Text.ElideRight
            visible: text !== ""
        }
        Text {
            width: parent.width
            text: card.view.summary
            textFormat: Text.PlainText
            maximumLineCount: 1
            color: Theme.text
            font.family: Theme.sans
            font.pixelSize: 14
            font.bold: true
            elide: Text.ElideRight
        }
        Text {
            width: parent.width
            text: card.view.body.trim()
            textFormat: Text.PlainText
            color: Theme.muted
            font.family: Theme.sans
            font.pixelSize: 12
            wrapMode: Text.Wrap
            elide: Text.ElideRight
            maximumLineCount: 3
            visible: text !== ""
        }
    }

    // Dismiss
    Rectangle {
        width: 20
        height: 20
        radius: 10
        anchors.top: parent.top
        anchors.right: parent.right
        color: closeArea.containsMouse ? Theme.surfaceHi : "transparent"
        Behavior on color { Feedback {} }
        Repeater {
            model: [45, -45]
            Rectangle {
                required property int modelData
                anchors.centerIn: parent
                width: 10
                height: 1.5
                radius: 0.75
                rotation: modelData
                color: closeArea.containsMouse ? Theme.text : Theme.muted
                Behavior on color { Feedback {} }
            }
        }
        MouseArea {
            id: closeArea
            anchors.fill: parent
            // Missing it would open the notification
            anchors.margins: -8
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: card.dismiss()
        }
    }

    Countdown {
        id: time
        anchors.bottom: parent.bottom
        anchors.bottomMargin: -6
        width: parent.width
        // Waits its turn behind another stage
        held: card.isl.hovered || !card.active
        onEnded: {
            if (card.note?.transient) card.note.expire();
            card.note = null;
        }
    }
}
