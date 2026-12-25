import QtQuick
import qs.services

// Dictation (Ctrl+Space): what the microphone hears. While a tool or the dashboard is
// open it shows as a DictateRow next to the clock instead.
Stage {
    id: card
    name: "dictate"
    wanted: Dictation.busy
    quick: true
    islandW: 320
    side: 16
    topGap: 4
    body: 60
    height: 44

    Waveform {
        anchors.centerIn: parent
        barWidth: 6
        spacing: 3
        tallest: 40
    }
}
