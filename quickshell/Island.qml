import Quickshell
import Quickshell.Hyprland
import Quickshell.Services.Mpris
import Quickshell.Services.Notifications
import Quickshell.Services.Pipewire
import Quickshell.Widgets
import QtQuick

// The island in the middle of the bar. What it shows, highest priority first:
//   dash    click it: calendar, media, volume, quick buttons, notifications
//   notif   a notification arrived: shown until the line under it runs out
//   media   hover it while something plays: a player card
//   volume  for a moment after the volume changes
//   ws      for a moment after switching workspace
//   idle    date and time (a dot pulses while music plays)
// Mode switching, the "squeeze" bump, the run-out line and the spring values are
// adapted from DarkShadowShell's DynIsland.qml (MIT, github.com/shadowww-dev/DarkShadowShell).
Item {
    id: isl

    property var barWindow
    readonly property alias shape: shape

    // ---- data -------------------------------------------------------------
    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }
    readonly property date now: clock.date

    readonly property MprisPlayer player: {
        const ps = Mpris.players.values;
        return ps.find(p => p.isPlaying) ?? ps[0] ?? null;
    }
    readonly property bool playing: player?.isPlaying ?? false

    readonly property PwNode sink: Pipewire.defaultAudioSink
    PwObjectTracker { objects: [isl.sink] }
    readonly property real volume: sink?.audio?.volume ?? 0
    readonly property bool muted: sink?.audio?.muted ?? false

    readonly property int wsId: Hyprland.focusedWorkspace?.id ?? 1

    // ---- state ------------------------------------------------------------
    property bool dashOpen: false
    property var note: null
    property string flash: ""          // "volume" | "ws", shown for a moment

    readonly property string mode: dashOpen ? "dash"
        : note ? "notif"
        : (hover.hovered && player) ? "media"
        : flash !== "" ? flash
        : "idle"

    function show(what, ms) {
        if (flash !== what) bump.restart();
        flash = what;
        flashTimer.interval = ms;
        flashTimer.restart();
    }
    Timer {
        id: flashTimer
        onTriggered: isl.flash = ""
    }

    // Don't flash for the values that arrive at startup
    property bool ready: false
    Timer {
        running: true
        interval: 2000
        onTriggered: isl.ready = true
    }
    onVolumeChanged: if (ready) show("volume", 1600)
    onMutedChanged: if (ready) show("volume", 1600)
    onWsIdChanged: if (ready && flash !== "volume") show("ws", 1000)

    onDashOpenChanged: if (dashOpen) { note = null; shape.forceActiveFocus(); }

    // Notifications: show the newest; it stays while the line runs out
    Connections {
        target: Notifs
        function onArrived(n) {
            if (isl.dashOpen) return;
            isl.note = n;
            bump.restart();
            noteRun.stop();
            isl.noteLeft = 1;
            noteRun.duration = n.urgency === NotificationUrgency.Critical ? 10000 : 5000;
            noteRun.start();
        }
    }
    Connections {
        target: isl.note
        ignoreUnknownSignals: true
        function onClosed() { isl.note = null; }
    }
    property real noteLeft: 1
    NumberAnimation {
        id: noteRun
        target: isl
        property: "noteLeft"
        to: 0
        paused: running && hover.hovered
    }
    onNoteLeftChanged: if (noteLeft <= 0.001 && note) endNote()
    function endNote() {
        if (note?.transient) note.expire();
        note = null;
    }
    function openNote() {
        const n = note;
        if (!n) return;
        const act = n.actions.find(a => a.identifier === "default") ?? n.actions[0];
        if (act) act.invoke();
        else if (n.desktopEntry) Quickshell.execDetached(["gtk-launch", n.desktopEntry]);
        endNote();
    }

    // Clicking anywhere else closes the dashboard
    HyprlandFocusGrab {
        windows: isl.barWindow ? [isl.barWindow] : []
        active: isl.dashOpen
        onCleared: isl.dashOpen = false
    }

    // A small squeeze when something new appears, like a drop landing
    property real squeeze: 0
    SequentialAnimation {
        id: bump
        NumberAnimation { target: isl; property: "squeeze"; to: 1; duration: 110; easing.type: Easing.OutQuad }
        NumberAnimation { target: isl; property: "squeeze"; to: 0; duration: 420; easing.type: Easing.OutBack; easing.overshoot: 2.2 }
    }

    // ---- size per mode ----------------------------------------------------
    readonly property real wantW: mode === "dash" ? 660
        : mode === "notif" ? 440
        : mode === "media" ? 400
        : mode === "volume" ? 240
        : mode === "ws" ? wsRow.implicitWidth + 32
        : idleRow.implicitWidth + 32
    readonly property real wantH: mode === "dash" ? 356
        : mode === "notif" ? 92
        : mode === "media" ? 128
        : Theme.pillHeight

    implicitWidth: shape.width
    implicitHeight: shape.y + shape.height

    Rectangle {
        id: shape
        anchors.horizontalCenter: parent.horizontalCenter
        y: (Theme.barHeight - Theme.pillHeight) / 2
        width: isl.wantW
        height: isl.wantH
        radius: Math.min(height / 2, 22)
        color: Theme.surface
        clip: true

        Behavior on width { SpringAnimation { spring: 3; damping: 0.36; epsilon: 0.4 } }
        Behavior on height { SpringAnimation { spring: 3; damping: 0.36; epsilon: 0.4 } }

        transform: Scale {
            origin.x: shape.width / 2
            origin.y: 0
            xScale: 1 + 0.05 * isl.squeeze
            yScale: 1 - 0.08 * isl.squeeze
        }

        Keys.onEscapePressed: isl.dashOpen = false

        HoverHandler { id: hover }

        // Click the island: open a notification, or open the dashboard
        MouseArea {
            anchors.fill: parent
            cursorShape: isl.mode === "dash" ? Qt.ArrowCursor : Qt.PointingHandCursor
            onClicked: {
                if (isl.mode === "notif") isl.openNote();
                else if (!isl.dashOpen) isl.dashOpen = true;
            }
        }

        // ---- idle: date and time -----------------------------------------
        Row {
            id: idleRow
            anchors.centerIn: parent
            spacing: 8
            opacity: isl.mode === "idle" ? 1 : 0
            visible: opacity > 0
            Behavior on opacity { NumberAnimation { duration: 150 } }

            Rectangle {
                visible: isl.playing
                anchors.verticalCenter: parent.verticalCenter
                width: 6
                height: 6
                radius: 3
                color: Theme.accent
                SequentialAnimation on opacity {
                    running: isl.playing
                    loops: Animation.Infinite
                    NumberAnimation { to: 0.3; duration: 800; easing.type: Easing.InOutSine }
                    NumberAnimation { to: 1; duration: 800; easing.type: Easing.InOutSine }
                }
            }
            Text {
                text: Qt.formatDateTime(isl.now, "ddd d  hh:mm")
                color: Theme.text
                font.family: Theme.mono
                font.pixelSize: 13
                font.bold: true
            }
        }

        // ---- volume -------------------------------------------------------
        Row {
            anchors.centerIn: parent
            spacing: 10
            opacity: isl.mode === "volume" ? 1 : 0
            visible: opacity > 0
            Behavior on opacity { NumberAnimation { duration: 150 } }

            Icon {
                text: isl.muted ? "" : ""
                color: isl.muted ? Theme.alert : Theme.text
                width: 16
                anchors.verticalCenter: parent.verticalCenter
            }
            Level {
                anchors.verticalCenter: parent.verticalCenter
                width: 140
                value: isl.volume
                dimmed: isl.muted
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: Math.round(isl.volume * 100)
                color: Theme.text
                font.family: Theme.mono
                font.pixelSize: 12
                width: 24
            }
        }

        // ---- workspace ----------------------------------------------------
        Row {
            id: wsRow
            anchors.centerIn: parent
            opacity: isl.mode === "ws" ? 1 : 0
            visible: opacity > 0
            Behavior on opacity { NumberAnimation { duration: 150 } }

            Text {
                text: "Workspace " + isl.wsId
                color: Theme.text
                font.family: Theme.sans
                font.pixelSize: 13
                font.bold: true
            }
        }

        // ---- notification -------------------------------------------------
        Item {
            anchors.fill: parent
            anchors.margins: 14
            opacity: isl.mode === "notif" && shape.height > 70 ? 1 : 0
            visible: opacity > 0
            Behavior on opacity { NumberAnimation { duration: 160 } }

            ClippingRectangle {
                id: noteIcon
                width: 48
                height: 48
                anchors.verticalCenter: parent.verticalCenter
                anchors.verticalCenterOffset: -3
                radius: 12
                color: Theme.surfaceHi

                Image {
                    anchors.fill: parent
                    source: Notifs.iconFor(isl.note)
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    visible: status === Image.Ready
                }
                Icon {
                    anchors.centerIn: parent
                    text: ""
                    color: Theme.muted
                    visible: Notifs.iconFor(isl.note) === ""
                }
            }

            Column {
                anchors {
                    left: noteIcon.right
                    leftMargin: 14
                    right: parent.right
                    verticalCenter: noteIcon.verticalCenter
                }
                spacing: 2

                Text {
                    width: parent.width
                    text: (isl.note?.appName ?? "").toUpperCase()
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
                    text: isl.note?.summary ?? ""
                    color: Theme.text
                    font.family: Theme.sans
                    font.pixelSize: 14
                    font.bold: true
                    elide: Text.ElideRight
                }
                Text {
                    width: parent.width
                    text: isl.note?.body ?? ""
                    textFormat: Text.PlainText
                    color: Theme.muted
                    font.family: Theme.sans
                    font.pixelSize: 12
                    elide: Text.ElideRight
                    maximumLineCount: 1
                    visible: text !== ""
                }
            }

            // Time left
            Rectangle {
                anchors.bottom: parent.bottom
                anchors.bottomMargin: -6
                anchors.horizontalCenter: parent.horizontalCenter
                width: parent.width * isl.noteLeft
                height: 2
                radius: 1
                color: Theme.accent
                opacity: 0.6
            }
        }

        // ---- media card ---------------------------------------------------
        Item {
            id: media
            anchors.fill: parent
            anchors.margins: 16
            opacity: isl.mode === "media" && shape.height > 100 ? 1 : 0
            visible: opacity > 0
            Behavior on opacity { NumberAnimation { duration: 160 } }

            Timer {
                running: media.visible && isl.playing
                interval: 1000
                repeat: true
                onTriggered: isl.player?.positionChanged()
            }

            MediaRow {
                anchors.fill: parent
                player: isl.player
                artSize: 96
            }
        }

        // ---- dashboard ----------------------------------------------------
        Dash {
            anchors.fill: parent
            anchors.margins: 20
            isl: isl
            opacity: isl.mode === "dash" && shape.height > 300 ? 1 : 0
            visible: opacity > 0
            Behavior on opacity { NumberAnimation { duration: 180 } }
        }
    }
}
