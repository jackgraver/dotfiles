import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Services.Mpris
import Quickshell.Services.Pipewire
import QtQuick
import qs
import qs.components
import qs.services

// The island in the middle of the bar. The top row always shows the date and time, with
// a slot next to it for volume or dictation; what it grows into is a Stage (Stage.qml,
// which says how to add one). The first in `stages` that wants to show does.
// The "squeeze" bump, the run-out line and the spring values are adapted from
// DarkShadowShell's DynIsland.qml (MIT, github.com/shadowww-dev/DarkShadowShell).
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

    // The one playing, or the last that was: pausing doesn't hand the card to another
    readonly property MprisPlayer nowPlaying: Mpris.players.values.find(p => p.isPlaying) ?? null
    property MprisPlayer lastPlaying: null
    onNowPlayingChanged: if (nowPlaying) lastPlaying = nowPlaying
    readonly property MprisPlayer player: {
        const ps = Mpris.players.values;
        return nowPlaying ?? ps.find(p => p === lastPlaying) ?? ps[0] ?? null;
    }
    readonly property bool playing: player?.isPlaying ?? false

    readonly property PwNode sink: Pipewire.defaultAudioSink
    PwObjectTracker { objects: [isl.sink] }
    readonly property real volume: sink?.audio?.volume || 0
    readonly property bool muted: sink?.audio?.muted ?? false

    // ---- stages -----------------------------------------------------------
    // What the island can grow into, most important first
    readonly property list<Stage> stages: [
        runCard,      // Super+X: type a command and run it, or some maths
        appsCard,     // Super+Space: find an app and open it (type > for a command)
        clipCard,     // Super+V: paste something copied before
        dashCard,     // click it: calendar, media, volume, quick buttons, notifications
        dictateCard,  // Ctrl+Space: what the microphone hears
        shotCard,     // a screenshot was taken: edit or save it
        noteCard,     // a notification arrived
        mediaCard     // hover it while something plays
    ]
    readonly property Stage stage: stages.find(s => s.wanted) ?? null

    // The summoned stage that is open, by name, or ""
    property string opened: ""
    function toggle(name) { opened = opened === name ? "" : name; }
    function close() { opened = ""; }
    onOpenedChanged: {
        if (opened === "") return;
        for (const s of stages) if (!s.summoned) s.drop();
        stages.find(s => s.name === opened).open();
    }

    // The stage's name, or with none "volume" for a moment after it changes, or "idle"
    readonly property string mode: stage ? stage.name : volumeTimer.running ? "volume" : "idle"
    // What the slot next to the clock holds
    readonly property string inline: Dictation.busy && stage !== dictateCard ? "dictate"
        : mode === "volume" ? "volume"
        : ""

    // Something else was showing under the pointer: no media card until it leaves and
    // comes back, or closing the one would bring up the other
    property bool holdMedia: false
    readonly property alias hovered: hover.hovered
    onStageChanged: if (hovered && stage && stage !== mediaCard) holdMedia = true

    property string screenName: ""

    // For scripted checks: `qs ipc call island state`
    IpcHandler {
        target: "island"
        function state(): string {
            const cards = { volume: volumeCard.progress, dictateRow: dictateInline.progress };
            for (const s of isl.stages) cards[s.name] = s.progress;
            return JSON.stringify(Object.assign({
                mode: isl.mode, opened: isl.opened, hovered: isl.hovered, cards: cards,
                inline: isl.inline, dictation: Dictation.phase,
                levels: Dictation.levels, clockX: clockText.x + shape.x,
                holdMedia: isl.holdMedia, playing: isl.playing, player: isl.player !== null,
                shape: { x: shape.x, y: shape.y, w: shape.width, h: shape.height },
                mask: { x: maskBox.x, y: maskBox.y, w: maskBox.width, h: maskBox.height }
            }, ...isl.stages.map(s => s.report())));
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

    function showVolume() {
        // The values that arrive at startup aren't changes
        if (startup.running) return;
        if (!volumeTimer.running) bump();
        volumeTimer.restart();
    }
    onVolumeChanged: showVolume()
    onMutedChanged: showVolume()
    Timer {
        id: volumeTimer
        interval: Motion.volumeShown
    }
    Timer {
        id: startup
        running: true
        interval: Motion.startupQuiet
    }

    // Clicking anywhere else closes what was summoned. A tool's grab holds only the
    // island's window: the grab is what moves the keyboard to it, and with the bar in
    // the list too the keys don't arrive.
    readonly property bool typing: opened !== "" && opened !== "dash"
    HyprlandFocusGrab {
        windows: isl.typing ? isl.grabWindows.slice(0, 1) : isl.grabWindows
        active: isl.opened !== ""
        onCleared: isl.close()
    }

    // A small squeeze when something new appears, like a drop landing
    property real squeeze: 0
    function bump() { squeezeRun.restart(); }
    SequentialAnimation {
        id: squeezeRun
        NumberAnimation { target: isl; property: "squeeze"; to: 1; duration: Motion.bumpIn; easing.type: Easing.OutQuad }
        NumberAnimation { target: isl; property: "squeeze"; to: 0; duration: Motion.bumpOut; easing.type: Easing.OutBack; easing.overshoot: Motion.bumpOvershoot }
    }

    // ---- size -------------------------------------------------------------
    readonly property real slotGap: 9
    readonly property real wantSlot: inline === "dictate" ? dictateRow.width + slotGap
        : inline === "volume" ? volumeRow.width + slotGap
        : 0
    readonly property real headerW: Math.round(clockText.implicitWidth + wantSlot) + 30
    readonly property real wantW: Math.max(stage?.islandW ?? 0, headerW)
    readonly property real wantH: Theme.pillHeight + (stage?.body ?? 0)
    // How far the shape reaches below the top row right now
    readonly property real openBody: shape.height - Theme.pillHeight

    // What a key asked for opens on a quicker spring than what the pointer hovered into
    readonly property var growth: stage?.quick || inline === "dictate" ? Motion.summon : Motion.grow
    GrowingSize { id: sizeW; to: isl.wantW; growth: isl.growth }
    GrowingSize { id: sizeH; to: isl.wantH; growth: isl.growth }
    GrowingSize { id: slot; to: isl.wantSlot; growth: isl.growth }

    // The window's input region follows this, not the animating shape: moving the
    // region every frame makes the compositor redo it every frame. It starts at the
    // screen edge, so the pixels above the island count as the island, and while the
    // dashboard is open it reaches past it: leaving that margin closes it.
    readonly property alias mask: maskBox
    readonly property real reach: 80
    Item {
        id: maskBox
        readonly property real pad: isl.opened === "dash" ? isl.reach : 0
        x: Math.round((isl.width - width) / 2)
        y: 0
        width: isl.wantW + 2 * pad
        height: shape.y + isl.wantH + pad
    }
    readonly property real roomW: dashCard.islandW + 2 * reach
    readonly property real roomH: shape.y + Theme.pillHeight + dashCard.body + reach

    // On the root rather than the shape, so it covers the whole input region
    HoverHandler {
        id: hover
        onHoveredChanged: {
            isl.holdMedia = hovered && isl.stage !== null && isl.stage !== mediaCard;
            if (hovered) leaveTimer.stop();
            else if (isl.opened === "dash") leaveTimer.restart();
        }
    }
    // Opening the dashboard grows the input region and starts the focus grab, and the
    // compositor can send a brief leave for either: only a pointer that stays out closes it
    Timer {
        id: leaveTimer
        interval: Motion.leaveGrace
        onTriggered: if (!hover.hovered && isl.opened === "dash") isl.close()
    }

    // A click in the margin around the open dashboard closes it
    MouseArea {
        anchors.fill: maskBox
        onClicked: isl.close()
    }

    // Click the island: what the stage does with it, or else the dashboard. A summoned
    // stage closes from the top row.
    MouseArea {
        x: shape.x
        width: shape.width
        height: shape.y + shape.height
        cursorShape: Qt.PointingHandCursor
        onClicked: m => {
            if (isl.opened !== "") {
                if (m.y < shape.y + Theme.pillHeight) isl.close();
            } else if (!isl.stage?.click()) isl.toggle("dash");
        }
    }

    Rectangle {
        id: shape
        x: Math.round((isl.width - width) / 2)
        y: (Theme.barHeight - Theme.pillHeight) / 2
        width: Math.round(sizeW.at)
        height: Math.round(sizeH.at)
        radius: Math.min(height / 2, 22)
        color: Theme.surface
        clip: true

        transform: Scale {
            origin.x: shape.width / 2
            origin.y: 0
            xScale: 1 + 0.05 * isl.squeeze
            yScale: 1 - 0.08 * isl.squeeze
        }

        Keys.onEscapePressed: isl.close()

        // ---- top row ---------------------------------------------------
        Item {
            id: header
            width: parent.width
            height: Theme.pillHeight

            // The clock, and next to it a slot that opens for volume or dictation. The two
            // are centred on the island, not the springing shape, so the clock only
            // moves as far as the slot has opened.
            Text {
                id: clockText
                x: Math.round((isl.width - implicitWidth - slot.at) / 2) - shape.x
                anchors.verticalCenter: parent.verticalCenter
                text: Qt.formatDateTime(isl.now, "ddd d  h:mm AP")
                color: Theme.text
                font.family: Theme.mono
                font.pixelSize: 13
                font.bold: true
            }

            Card {
                id: volumeCard
                anchors.verticalCenter: parent.verticalCenter
                x: clockText.x + clockText.implicitWidth + isl.slotGap
                width: volumeRow.width
                height: volumeRow.height
                active: isl.inline === "volume"
                body: volumeRow.width + isl.slotGap
                openBody: slot.at

                Row {
                    id: volumeRow
                    spacing: 8

                    Rectangle { width: 1; height: 12; color: Theme.dim; anchors.verticalCenter: parent.verticalCenter }
                    Icon {
                        anchors.verticalCenter: parent.verticalCenter
                        width: 15
                        text: isl.muted ? "\uf6a9" : "\uf028"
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

            Card {
                id: dictateInline
                anchors.verticalCenter: parent.verticalCenter
                x: clockText.x + clockText.implicitWidth + isl.slotGap
                width: dictateRow.width
                height: dictateRow.height
                active: isl.inline === "dictate"
                body: dictateRow.width + isl.slotGap
                openBody: slot.at
                revealFrom: Motion.summonRevealFrom
                fade: Motion.summonFade

                DictateRow {
                    id: dictateRow
                }
            }
        }

        // ---- what it grows into -----------------------------------------
        RunCard { id: runCard; isl: isl }
        AppsCard { id: appsCard; isl: isl }
        ClipCard { id: clipCard; isl: isl }
        Dash { id: dashCard; isl: isl }
        DictateCard { id: dictateCard; isl: isl }
        ShotCard { id: shotCard; isl: isl }
        NoteCard { id: noteCard; isl: isl }
        MediaCard { id: mediaCard; isl: isl }
    }
}
