import Quickshell
import Quickshell.Hyprland
import Quickshell.Services.Mpris
import Quickshell.Services.Pipewire
import Quickshell.Widgets
import QtQuick

// The island in the middle of the bar.
//   idle    the clock (a dot pulses while music plays)
//   volume  for a moment after the volume changes
//   ws      for a moment after switching workspace
//   media   hover it while something is playing: grows into a player card
// Mode switching, the "squeeze" bump and the spring values are adapted from
// DarkShadowShell's DynIsland.qml (MIT, github.com/shadowww-dev/DarkShadowShell).
Item {
    id: isl

    readonly property alias shape: shape

    // ---- data -------------------------------------------------------------
    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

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
    property string flash: ""          // "volume" | "ws", shown for a moment
    readonly property bool expanded: hover.hovered && player !== null
    readonly property string mode: expanded ? "media" : (flash !== "" ? flash : "idle")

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

    // A small squeeze when something new appears, like a drop landing
    property real squeeze: 0
    SequentialAnimation {
        id: bump
        NumberAnimation { target: isl; property: "squeeze"; to: 1; duration: 110; easing.type: Easing.OutQuad }
        NumberAnimation { target: isl; property: "squeeze"; to: 0; duration: 420; easing.type: Easing.OutBack; easing.overshoot: 2.2 }
    }

    // ---- size per mode ----------------------------------------------------
    readonly property real wantW: mode === "media" ? 400
        : mode === "volume" ? 240
        : mode === "ws" ? wsRow.implicitWidth + 32
        : idleRow.implicitWidth + 32
    readonly property real wantH: mode === "media" ? 128 : Theme.pillHeight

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

        HoverHandler { id: hover }

        // ---- idle: clock --------------------------------------------------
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
                text: Qt.formatDateTime(clock.date, "ddd d  hh:mm")
                color: Theme.text
                font.family: Theme.mono
                font.pixelSize: 13
                font.bold: true
            }
        }

        // ---- volume -------------------------------------------------------
        Row {
            id: volRow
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
            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                width: 140
                height: 6
                radius: 3
                color: Theme.dim
                Rectangle {
                    width: parent.width * Math.min(1, isl.volume)
                    height: parent.height
                    radius: 3
                    color: isl.muted ? Theme.muted : Theme.accent
                    Behavior on width { SpringAnimation { spring: 5; damping: 0.5; epsilon: 0.3 } }
                }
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

        // ---- media card ---------------------------------------------------
        Item {
            id: media
            anchors.fill: parent
            anchors.margins: 16
            // Fade in once the shape has mostly grown
            opacity: isl.mode === "media" && shape.height > 100 ? 1 : 0
            visible: opacity > 0
            Behavior on opacity { NumberAnimation { duration: 160 } }

            // Keep the progress bar moving
            Timer {
                running: media.visible && isl.playing
                interval: 1000
                repeat: true
                onTriggered: isl.player?.positionChanged()
            }

            ClippingRectangle {
                id: art
                width: 96
                height: 96
                anchors.verticalCenter: parent.verticalCenter
                radius: 14
                color: Theme.surfaceHi

                Image {
                    anchors.fill: parent
                    source: isl.player?.trackArtUrl ?? ""
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                }
            }

            Column {
                anchors {
                    left: art.right
                    leftMargin: 16
                    right: parent.right
                    verticalCenter: parent.verticalCenter
                }
                spacing: 4

                Text {
                    width: parent.width
                    text: isl.player?.trackTitle || "Unknown title"
                    color: Theme.text
                    font.family: Theme.sans
                    font.pixelSize: 15
                    font.bold: true
                    elide: Text.ElideRight
                }
                Text {
                    width: parent.width
                    text: isl.player?.trackArtist || (isl.player?.identity ?? "")
                    color: Theme.muted
                    font.family: Theme.sans
                    font.pixelSize: 12
                    elide: Text.ElideRight
                }

                Item { width: 1; height: 6 }

                // Progress
                Rectangle {
                    width: parent.width
                    height: 4
                    radius: 2
                    color: Theme.dim
                    visible: isl.player?.lengthSupported ?? false
                    Rectangle {
                        height: parent.height
                        radius: 2
                        color: Theme.accent
                        width: isl.player && isl.player.length > 0
                            ? parent.width * Math.min(1, isl.player.position / isl.player.length) : 0
                    }
                }

                Item { width: 1; height: 4 }

                Row {
                    spacing: 22
                    MediaButton {
                        glyph: ""
                        enabled: isl.player?.canGoPrevious ?? false
                        onClicked: isl.player.previous()
                    }
                    MediaButton {
                        glyph: isl.playing ? "" : ""
                        enabled: isl.player?.canTogglePlaying ?? false
                        onClicked: isl.player.togglePlaying()
                    }
                    MediaButton {
                        glyph: ""
                        enabled: isl.player?.canGoNext ?? false
                        onClicked: isl.player.next()
                    }
                }
            }
        }
    }
}
