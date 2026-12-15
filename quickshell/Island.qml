import Quickshell
import Quickshell.Hyprland
import Quickshell.Services.Mpris
import Quickshell.Services.Notifications
import Quickshell.Services.Pipewire
import Quickshell.Widgets
import QtQuick

// The island in the middle of the bar. The top row always shows the orb and the
// date and time; everything else grows next to it or out of it:
//   dash    click it: calendar, media, volume, quick buttons, notifications
//   notif   a notification arrived: shown until the line under it runs out
//   media   hover it while something plays: a player card
//   volume  for a moment after the volume changes (inline, next to the clock)
//   ws      for a moment after switching workspace (inline)
//   idle    just the top row
// Mode switching, the "squeeze" bump, the run-out line and the spring values are
// adapted from DarkShadowShell's DynIsland.qml (MIT, github.com/shadowww-dev/DarkShadowShell).
Item {
    id: isl

    // Windows that count as inside for the dashboard's click-outside-to-close
    property var grabWindows: []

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

    // ---- state ------------------------------------------------------------
    property bool dashOpen: false
    property var note: null
    property string flash: ""          // "volume", shown for a moment

    readonly property string mode: dashOpen ? "dash"
        : note ? "notif"
        : (hover.hovered && player && !holdMedia) ? "media"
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
        // The pointer is usually still on the island: don't switch to the media card until it leaves
        if (hover.hovered) holdMedia = true;
        note = null;
    }
    property bool holdMedia: false
    function openNote() {
        const n = note;
        if (!n) return;
        const act = n.actions.find(a => a.identifier === "default") ?? n.actions[0];
        if (hover.hovered) holdMedia = true;
        note = null;
        // Opened means seen, so it leaves the dashboard list too. Invoking an action
        // already dismisses it unless the app marked it resident.
        if (act) {
            const resident = n.resident;
            act.invoke();
            if (resident) n.dismiss();
        } else {
            if (n.desktopEntry) Quickshell.execDetached(["gtk-launch", n.desktopEntry]);
            n.dismiss();
        }
    }

    // Clicking anywhere else closes the dashboard
    HyprlandFocusGrab {
        windows: isl.grabWindows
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
    // Each card has a fixed size, so its layout never changes while the island springs
    readonly property real dashW: 660
    readonly property real notifW: 440
    readonly property real mediaW: 400
    readonly property real headerW: Math.round(headerRow.implicitWidth) + 30
    readonly property real wantW: mode === "dash" ? dashW
        : mode === "notif" ? Math.max(notifW, headerW)
        : mode === "media" ? Math.max(mediaW, headerW)
        : headerW
    readonly property real body: mode === "dash" ? 344
        : mode === "notif" ? 78
        : mode === "media" ? 116
        : 0
    readonly property real wantH: Theme.pillHeight + body

    // The springs run on these; the shape rounds them so its edges and text sit on whole pixels
    property real curW: wantW
    property real curH: wantH
    // Growing uses a stiffer (faster) spring than shrinking
    readonly property real growSpring: 4
    readonly property real shrinkSpring: 3
    property bool growingW: false
    property bool growingH: false
    onWantWChanged: growingW = wantW > curW
    onWantHChanged: growingH = wantH > curH
    Behavior on curW { SpringAnimation { spring: isl.growingW ? isl.growSpring : isl.shrinkSpring; damping: 0.36; epsilon: 0.4 } }
    Behavior on curH { SpringAnimation { spring: isl.growingH ? isl.growSpring : isl.shrinkSpring; damping: 0.36; epsilon: 0.4 } }

    // The window's input region follows this, not the animating shape: moving the
    // region every frame makes the compositor redo it every frame
    readonly property alias mask: maskBox
    Item {
        id: maskBox
        x: Math.round((isl.width - width) / 2)
        y: shape.y
        width: isl.wantW
        height: isl.wantH
    }

    implicitWidth: wantW
    implicitHeight: shape.y + wantH

    Rectangle {
        id: shape
        x: Math.round((isl.width - width) / 2)
        y: (Theme.barHeight - Theme.pillHeight) / 2
        width: Math.round(isl.curW)
        height: Math.round(isl.curH)
        radius: Math.min(height / 2, 22)
        color: Theme.surface
        clip: true

        transform: Scale {
            origin.x: shape.width / 2
            origin.y: 0
            xScale: 1 + 0.05 * isl.squeeze
            yScale: 1 - 0.08 * isl.squeeze
        }

        Keys.onEscapePressed: isl.dashOpen = false

        HoverHandler {
            id: hover
            onHoveredChanged: if (!hovered) isl.holdMedia = false
        }

        // Click the island: open a notification, or toggle the dashboard from the top row
        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: m => {
                if (isl.mode === "notif") isl.openNote();
                else if (!isl.dashOpen) isl.dashOpen = true;
                else if (m.y < Theme.pillHeight) isl.dashOpen = false;
            }
        }

        // ---- top row: date and time, inline volume -------------------
        Item {
            id: header
            width: parent.width
            height: Theme.pillHeight

            Row {
                id: headerRow
                // Centred on the island, not the springing shape, so it holds still
                x: Math.round((isl.width - width) / 2) - shape.x
                y: Math.round((parent.height - height) / 2)
                spacing: 9

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: Qt.formatDateTime(isl.now, "ddd d  h:mm AP")
                    color: Theme.text
                    font.family: Theme.mono
                    font.pixelSize: 13
                    font.bold: true
                }

                // Volume, inline
                Row {
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 8
                    visible: opacity > 0
                    opacity: isl.mode === "volume" ? 1 : 0
                    Behavior on opacity { NumberAnimation { duration: 140 } }

                    Rectangle { width: 1; height: 12; color: Theme.dim; anchors.verticalCenter: parent.verticalCenter }
                    Icon {
                        anchors.verticalCenter: parent.verticalCenter
                        width: 15
                        text: isl.muted ? "" : ""
                        color: isl.muted ? Theme.alert : Theme.accent
                    }
                    Level {
                        anchors.verticalCenter: parent.verticalCenter
                        width: 90
                        value: isl.volume
                        dimmed: isl.muted
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        width: 22
                        text: Math.round(isl.volume * 100)
                        color: Theme.muted
                        font.family: Theme.mono
                        font.pixelSize: 12
                    }
                }
            }
        }

        // ---- notification -------------------------------------------------
        Item {
            anchors {
                top: header.bottom
                topMargin: 2
            }
            x: Math.round((isl.width - width) / 2) - shape.x
            width: isl.notifW - 28
            height: 62
            opacity: isl.mode === "notif" && shape.height > 80 ? 1 : 0
            visible: opacity > 0
            Behavior on opacity { NumberAnimation { duration: 160 } }

            ClippingRectangle {
                id: noteIcon
                width: 44
                height: 44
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
                    color: Theme.accent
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
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop { position: 0; color: Theme.violet }
                    GradientStop { position: 1; color: Theme.accent }
                }
            }
        }

        // ---- media card ---------------------------------------------------
        Item {
            id: media
            anchors {
                top: header.bottom
                topMargin: 4
            }
            x: Math.round((isl.width - width) / 2) - shape.x
            width: isl.mediaW - 32
            height: 96
            opacity: isl.mode === "media" && shape.height > 110 ? 1 : 0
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
                artSize: 88
            }
        }

        // ---- dashboard ----------------------------------------------------
        Dash {
            anchors {
                top: header.bottom
                topMargin: 10
            }
            x: Math.round((isl.width - width) / 2) - shape.x
            width: isl.dashW - 40
            height: 314
            isl: isl
            opacity: isl.mode === "dash" && shape.height > 320 ? 1 : 0
            visible: opacity > 0
            Behavior on opacity { NumberAnimation { duration: 180 } }
        }
    }
}
