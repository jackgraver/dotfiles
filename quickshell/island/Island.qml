import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Services.Mpris
import Quickshell.Services.Notifications
import Quickshell.Services.Pipewire
import Quickshell.Widgets
import QtQuick
import qs
import qs.components
import qs.services

// The island in the middle of the bar. The top row always shows the orb and the
// date and time; everything else grows next to it or out of it:
//   apps    Super+Space: find an app and open it (type > for a command)
//   run     Super+X: type a command and run it, or some maths
//   clip    Super+V: paste something copied before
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
    // Ticks every second because timers stand still during sleep: waiting for the next
    // minute would leave the old time up for as much as a minute after waking.
    SystemClock {
        id: clock
        precision: SystemClock.Seconds
    }
    readonly property int minute: Math.floor(clock.date.getTime() / 60000)
    readonly property date now: new Date(minute * 60000)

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
    // For scripted checks: `qs ipc call island state`
    IpcHandler {
        target: "island"
        function state(): string {
            return JSON.stringify({
                mode: isl.mode, dashOpen: isl.dashOpen, tool: isl.tool, hovered: hover.hovered,
                cards: { volume: volumeCard.progress, note: noteCard.progress,
                         media: mediaCard.progress, dash: dashCard.progress, run: runCard.progress,
                         apps: appsCard.progress, clip: clipCard.progress },
                runText: runCard.text, runOutput: runCard.output, runExit: runCard.exitCode,
                appsText: appsCard.text, apps: appsCard.results.map(a => a.name), appsSel: appsCard.sel,
                runAnswer: runCard.answer, clip: clipCard.results, clipSel: clipCard.sel,
                holdMedia: isl.holdMedia, playing: isl.playing, player: isl.player !== null,
                shape: { x: shape.x, y: shape.y, w: shape.width, h: shape.height },
                mask: { x: maskBox.x, y: maskBox.y, w: maskBox.width, h: maskBox.height }
            });
        }
        function notes(): string {
            return JSON.stringify(Notifs.list.map(n => ({ app: n.appName, summary: n.summary, body: n.body })));
        }
        // The island as it looks now, as a PNG (written a moment after this returns)
        function snapshot(path: string): void {
            isl.grabToImage(r => r.saveToFile(path));
        }
        function run(): void { isl.toggle("run"); }
        function apps(): void { isl.toggle("apps"); }
        function clip(): void { isl.toggle("clip"); }
    }

    property bool dashOpen: false
    // A keyboard tool open in the island: "run", "apps", "clip" or ""
    property string tool: ""
    function toggle(t) { tool = tool === t ? "" : t; }
    property var note: null
    property string flash: ""          // "volume", shown for a moment

    readonly property string mode: tool !== "" ? tool
        : dashOpen ? "dash"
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
        interval: Motion.startupQuiet
        onTriggered: isl.ready = true
    }
    onVolumeChanged: if (ready) show("volume", Motion.volumeShown)
    onMutedChanged: if (ready) show("volume", Motion.volumeShown)

    onToolChanged: {
        if (tool !== "") {
            dashOpen = false;
            note = null;
            ({ run: runCard, apps: appsCard, clip: clipCard })[tool].open();
        } else if (hover.hovered) {
            holdMedia = true;
        }
    }

    onDashOpenChanged: {
        if (dashOpen) {
            note = null;
            shape.forceActiveFocus();
        } else if (hover.hovered) {
            // Closing it means done with the island: no media card until the pointer comes back
            holdMedia = true;
        }
    }

    // Notifications: show the newest; it stays while the line runs out
    Connections {
        target: Notifs
        function onArrived(n) {
            if (isl.dashOpen || isl.tool !== "") return;
            isl.note = n;
            bump.restart();
            noteRun.stop();
            isl.noteLeft = 1;
            noteRun.duration = n.urgency === NotificationUrgency.Critical ? Motion.criticalNoteShown : Motion.noteShown;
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
    function dismissNote() {
        const n = note;
        if (!n) return;
        if (hover.hovered) holdMedia = true;
        note = null;
        n.dismiss();
    }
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

    // Clicking anywhere else closes the dashboard or the run field. The run field's grab
    // holds only the island's window: the grab is what moves the keyboard to it, and
    // with the bar in the list too the keys don't arrive.
    HyprlandFocusGrab {
        windows: isl.tool !== "" ? isl.grabWindows.slice(0, 1) : isl.grabWindows
        active: isl.dashOpen || isl.tool !== ""
        onCleared: {
            isl.dashOpen = false;
            isl.tool = "";
        }
    }

    // A small squeeze when something new appears, like a drop landing
    property real squeeze: 0
    SequentialAnimation {
        id: bump
        NumberAnimation { target: isl; property: "squeeze"; to: 1; duration: Motion.bumpIn; easing.type: Easing.OutQuad }
        NumberAnimation { target: isl; property: "squeeze"; to: 0; duration: Motion.bumpOut; easing.type: Easing.OutBack; easing.overshoot: Motion.bumpOvershoot }
    }

    // ---- size per mode ----------------------------------------------------
    // Each card has a fixed size, so its layout never changes while the island springs
    readonly property real dashW: 660
    readonly property real notifW: 440
    readonly property real mediaW: 400
    readonly property real runW: 560
    readonly property real appsW: 560
    readonly property real clipW: 560
    readonly property real headerW: Math.round(headerRow.implicitWidth) + 30
    readonly property real wantW: mode === "run" ? runW
        : mode === "apps" ? appsW
        : mode === "clip" ? clipW
        : mode === "dash" ? dashW
        : mode === "notif" ? Math.max(notifW, headerW)
        : mode === "media" ? Math.max(mediaW, headerW)
        : headerW
    readonly property real dashBody: 344
    readonly property real noteBody: 78
    readonly property real mediaBody: 116
    // The output box keeps the same 14px from the bottom edge as from the sides
    readonly property real runBody: runCard.implicitHeight + (runCard.hasOutput ? 20 : 12)
    readonly property real appsBody: appsCard.implicitHeight + 20
    readonly property real clipBody: clipCard.implicitHeight + 20
    readonly property real body: mode === "run" ? runBody
        : mode === "apps" ? appsBody
        : mode === "clip" ? clipBody
        : mode === "dash" ? dashBody
        : mode === "notif" ? noteBody
        : mode === "media" ? mediaBody
        : 0
    readonly property real wantH: Theme.pillHeight + body

    // The springs run on these; the shape rounds them so its edges and text sit on whole pixels
    property real curW: wantW
    property real curH: wantH
    // Growing uses a stiffer (faster) spring than shrinking
    property bool growingW: false
    property bool growingH: false
    onWantWChanged: growingW = wantW > curW
    onWantHChanged: growingH = wantH > curH
    // Keyboard tools open on a quicker spring: they were asked for, not hovered into
    Behavior on curW { Spring { preset: !isl.growingW ? Motion.shrink : isl.tool !== "" ? Motion.summon : Motion.grow } }
    Behavior on curH { Spring { preset: !isl.growingH ? Motion.shrink : isl.tool !== "" ? Motion.summon : Motion.grow } }

    // The window's input region follows this, not the animating shape: moving the
    // region every frame makes the compositor redo it every frame. It starts at the
    // screen edge, so the pixels above the island count as the island, and while the
    // dashboard is open it reaches past it: leaving that margin closes it.
    readonly property alias mask: maskBox
    readonly property real reach: 80
    Item {
        id: maskBox
        readonly property real pad: isl.dashOpen ? isl.reach : 0
        x: Math.round((isl.width - width) / 2)
        y: 0
        width: isl.wantW + 2 * pad
        height: shape.y + isl.wantH + pad
    }
    readonly property real roomW: dashW + 2 * reach
    readonly property real roomH: shape.y + Theme.pillHeight + dashBody + reach

    // On the root rather than the shape, so it covers the whole input region
    HoverHandler {
        id: hover
        onHoveredChanged: {
            if (hovered) {
                leaveTimer.stop();
                return;
            }
            isl.holdMedia = false;
            if (isl.dashOpen) leaveTimer.restart();
        }
    }
    // Opening the dashboard grows the input region and starts the focus grab, and the
    // compositor can send a brief leave for either: only a pointer that stays out closes it
    Timer {
        id: leaveTimer
        interval: Motion.leaveGrace
        onTriggered: if (!hover.hovered) isl.dashOpen = false
    }

    // A click in the margin around the open dashboard closes it
    MouseArea {
        anchors.fill: maskBox
        onClicked: isl.dashOpen = false
    }

    // Click the island: open a notification, or toggle the dashboard from the top row
    MouseArea {
        x: shape.x
        width: shape.width
        height: shape.y + shape.height
        cursorShape: Qt.PointingHandCursor
        onClicked: m => {
            if (isl.tool !== "") {
                if (m.y < shape.y + Theme.pillHeight) isl.tool = "";
            } else if (isl.mode === "notif") isl.openNote();
            else if (!isl.dashOpen) isl.dashOpen = true;
            else if (m.y < shape.y + Theme.pillHeight) isl.dashOpen = false;
        }
    }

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

        Keys.onEscapePressed: {
            isl.dashOpen = false;
            isl.tool = "";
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
                Card {
                    id: volumeCard
                    anchors.verticalCenter: parent.verticalCenter
                    width: volumeRow.width
                    height: volumeRow.height
                    active: isl.mode === "volume"

                    Row {
                        id: volumeRow
                        spacing: 8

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
        }

        // ---- notification -------------------------------------------------
        Card {
            id: noteCard
            anchors {
                top: header.bottom
                topMargin: 2
            }
            x: Math.round((isl.width - width) / 2) - shape.x
            width: isl.notifW - 28
            height: 62
            active: isl.mode === "notif"
            body: isl.noteBody
            openBody: shape.height - Theme.pillHeight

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
                    rightMargin: 22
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

            // Dismiss
            Rectangle {
                width: 20
                height: 20
                radius: 10
                anchors.top: parent.top
                anchors.right: parent.right
                color: closeArea.containsMouse ? Theme.surfaceHi : "transparent"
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
                    }
                }
                MouseArea {
                    id: closeArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: isl.dismissNote()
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
        Card {
            id: mediaCard
            anchors {
                top: header.bottom
                topMargin: 4
            }
            x: Math.round((isl.width - width) / 2) - shape.x
            width: isl.mediaW - 32
            height: 96
            active: isl.mode === "media"
            body: isl.mediaBody
            openBody: shape.height - Theme.pillHeight

            // Read the position as soon as the card is asked for, not a second after it
            // shows, so the progress bar is right by the time it fades in
            Timer {
                running: isl.mode === "media"
                interval: 1000
                repeat: true
                triggeredOnStart: true
                onTriggered: isl.player?.positionChanged()
            }

            MediaRow {
                anchors.fill: parent
                player: isl.player
                artSize: 88
            }
        }

        // ---- run a command ------------------------------------------------
        RunCard {
            id: runCard
            revealFrom: Motion.summonRevealFrom
            fade: Motion.summonFade
            anchors {
                top: header.bottom
                topMargin: 6
            }
            x: Math.round((isl.width - width) / 2) - shape.x
            width: isl.runW - 28
            height: implicitHeight
            active: isl.mode === "run"
            body: isl.runBody
            openBody: shape.height - Theme.pillHeight
            onDone: isl.tool = ""
        }

        // ---- find an app -------------------------------------------------
        AppsCard {
            id: appsCard
            revealFrom: Motion.summonRevealFrom
            fade: Motion.summonFade
            anchors {
                top: header.bottom
                topMargin: 6
            }
            x: Math.round((isl.width - width) / 2) - shape.x
            width: isl.appsW - 28
            height: implicitHeight
            active: isl.mode === "apps"
            body: isl.appsBody
            openBody: shape.height - Theme.pillHeight
            onDone: isl.tool = ""
            onToRun: isl.tool = "run"
        }

        // ---- copied before ------------------------------------------------
        ClipCard {
            id: clipCard
            revealFrom: Motion.summonRevealFrom
            fade: Motion.summonFade
            anchors {
                top: header.bottom
                topMargin: 6
            }
            x: Math.round((isl.width - width) / 2) - shape.x
            width: isl.clipW - 28
            height: implicitHeight
            active: isl.mode === "clip"
            body: isl.clipBody
            openBody: shape.height - Theme.pillHeight
            onDone: isl.tool = ""
        }

        // ---- dashboard ----------------------------------------------------
        Dash {
            id: dashCard
            anchors {
                top: header.bottom
                topMargin: 10
            }
            x: Math.round((isl.width - width) / 2) - shape.x
            width: isl.dashW - 40
            height: 314
            isl: isl
            active: isl.mode === "dash"
            body: isl.dashBody
            openBody: shape.height - Theme.pillHeight
        }
    }
}
