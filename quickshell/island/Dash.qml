import Quickshell
import Quickshell.Widgets
import QtQuick
import qs
import qs.components
import qs.services

// The island's dashboard (click the island). Left: time and calendar.
// Right: media, volume, quick buttons and notifications.
Stage {
    id: dash
    name: "dash"
    summoned: true
    islandW: 660
    side: 20
    topGap: 10
    body: 344
    height: 314

    function run(cmd) {
        dash.isl.close();
        Quickshell.execDetached(cmd);
    }

    // ---- left: time + calendar ------------------------------------------
    Column {
        id: left
        width: 236
        spacing: 2

        Row {
            spacing: 12

            Orb {
                width: 40
                height: 40
                anchors.verticalCenter: parent.verticalCenter
            }
            Column {
                anchors.verticalCenter: parent.verticalCenter
                Text {
                    text: {
                        const h = dash.isl.now.getHours();
                        return h < 5 ? "Good night" : h < 12 ? "Good morning" : h < 18 ? "Good afternoon" : "Good evening";
                    }
                    color: Theme.text
                    font.family: Theme.sans
                    font.pixelSize: 15
                    font.bold: true
                }
                Text {
                    text: Qt.formatDateTime(dash.isl.now, "dddd, MMMM d")
                    color: Theme.muted
                    font.family: Theme.sans
                    font.pixelSize: 12
                }
            }
        }
        Item { width: 1; height: 16 }
        Text {
            text: Qt.formatDateTime(dash.isl.now, "MMMM yyyy")
            color: Theme.accent
            font.family: Theme.sans
            font.pixelSize: 12
            font.bold: true
            leftPadding: 4
        }
        Item { width: 1; height: 6 }
        Calendar {
            today: dash.isl.now
        }
    }

    // ---- right ----------------------------------------------------------
    Column {
        id: right
        anchors {
            left: left.right
            leftMargin: 24
            right: parent.right
            top: parent.top
            bottom: parent.bottom
        }
        spacing: 14

        MediaRow {
            width: parent.width
            height: 60
            artSize: 56
            player: dash.isl.player
        }

        VolumeRow {
            width: parent.width
            node: dash.isl.sink
        }

        // Quick buttons
        Row {
            id: buttons
            width: parent.width
            spacing: 10
            readonly property real bw: (width - 3 * spacing) / 4

            QuickButton {
                width: buttons.bw
                glyph: ""
                label: "Quiet"
                on: Notifs.dnd
                onClicked: Notifs.dnd = !Notifs.dnd
            }
            QuickButton {
                width: buttons.bw
                glyph: ""
                label: "Settings"
                onClicked: dash.run(["env", "XDG_CURRENT_DESKTOP=GNOME", "gnome-control-center"])
            }
            QuickButton {
                width: buttons.bw
                glyph: ""
                label: "Lock"
                onClicked: dash.run(["loginctl", "lock-session"])
            }
            QuickButton {
                width: buttons.bw
                glyph: ""
                label: "Sleep"
                onClicked: dash.run(["systemctl", "suspend"])
            }
        }

        // Notifications
        Item {
            width: parent.width
            height: 16

            Text {
                text: "Notifications" + (Notifs.count > 0 ? "  " + Notifs.count : "")
                color: Theme.muted
                font.family: Theme.sans
                font.pixelSize: 11
                font.bold: true
            }
            Text {
                anchors.right: parent.right
                visible: Notifs.count > 0
                text: "Clear"
                color: clearArea.containsMouse ? Theme.accent : Theme.muted
                Behavior on color { Feedback {} }
                font.family: Theme.sans
                font.pixelSize: 11
                font.bold: true
                MouseArea {
                    id: clearArea
                    anchors.fill: parent
                    anchors.margins: -4
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Notifs.clearAll()
                }
            }
        }

        ListView {
            width: parent.width
            height: right.height - y
            clip: true
            spacing: 6
            // Keeps the rows that stay (and the scroll position) when one goes
            model: ScriptModel { values: Notifs.list.slice().reverse() }
            displaced: Transition { Spring { property: "y"; preset: Motion.slide } }
            boundsBehavior: Flickable.StopAtBounds

            Text {
                visible: Notifs.count === 0
                anchors.centerIn: parent
                text: "All caught up"
                color: Theme.muted
                font.family: Theme.sans
                font.pixelSize: 12
            }

            delegate: Rectangle {
                id: item
                required property var modelData
                width: ListView.view.width
                height: 50
                radius: 12
                color: itemArea.containsMouse || closeArea.containsMouse ? Theme.dim : Theme.surfaceHi
                Behavior on color { Feedback {} }

                MouseArea {
                    id: itemArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: if (Notifs.open(item.modelData)) dash.isl.close()
                }

                ClippingRectangle {
                    id: icon
                    x: 10
                    anchors.verticalCenter: parent.verticalCenter
                    width: 30
                    height: 30
                    radius: 8
                    color: Theme.surface
                    Icon {
                        anchors.centerIn: parent
                        text: "\uf0f3"
                        color: Theme.accent
                        visible: itemImage.status === Image.Null || itemImage.status === Image.Error
                    }
                    Image {
                        id: itemImage
                        anchors.fill: parent
                        source: Notifs.iconFor(item.modelData)
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                    }
                }

                Column {
                    anchors {
                        left: icon.right
                        leftMargin: 10
                        right: close.left
                        rightMargin: 8
                        verticalCenter: parent.verticalCenter
                    }
                    Text {
                        width: parent.width
                        text: item.modelData.summary
                        textFormat: Text.PlainText
                        maximumLineCount: 1
                        color: Theme.text
                        font.family: Theme.sans
                        font.pixelSize: 12
                        font.bold: true
                        elide: Text.ElideRight
                    }
                    Text {
                        width: parent.width
                        text: item.modelData.body || item.modelData.appName
                        textFormat: Text.PlainText
                        color: Theme.muted
                        font.family: Theme.sans
                        font.pixelSize: 11
                        elide: Text.ElideRight
                        maximumLineCount: 1
                    }
                }

                Icon {
                    id: close
                    anchors.right: parent.right
                    anchors.rightMargin: 12
                    anchors.verticalCenter: parent.verticalCenter
                    text: ""
                    font.pixelSize: 11
                    color: closeArea.containsMouse ? Theme.alert : Theme.muted
                    opacity: itemArea.containsMouse || closeArea.containsMouse ? 1 : 0
                    Behavior on color { Feedback {} }
                    Behavior on opacity { Fade {} }
                    MouseArea {
                        id: closeArea
                        anchors.fill: parent
                        anchors.margins: -6
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: item.modelData.dismiss()
                    }
                }
            }
        }
    }
}
