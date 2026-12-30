import QtQuick
import qs

// Hover the island while something plays: a player.
Stage {
    id: card
    name: "media"
    wanted: isl.hovered && isl.player !== null && !isl.holdMedia
    islandW: 400
    side: 16
    topGap: 4
    body: 116
    height: 96
    function report() {
        return { media: { title: media.title, subtitle: media.subtitle, left: media.timeLeft } };
    }

    // Read the position as soon as the card is asked for, not a second after it
    // shows, so the progress bar is right by the time it fades in
    Timer {
        running: card.active
        interval: 1000
        repeat: true
        triggeredOnStart: true
        onTriggered: card.isl.player?.positionChanged()
    }

    MediaRow {
        id: media
        anchors.fill: parent
        player: card.isl.player
        artSize: 88
    }
}
