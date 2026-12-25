import QtQuick
import qs
import qs.services

// The microphone's last two seconds as bars while it records, and the same bars with a
// light passing over them while the text is written.
Row {
    id: wave
    property real barWidth: 3
    property real tallest: 16

    height: tallest
    spacing: 2

    // Where the light is, from before the first bar to past the last
    property real light: 0
    NumberAnimation on light {
        running: Dictation.writing && wave.visible
        from: -0.3
        to: 1.3
        duration: Motion.working
        loops: Animation.Infinite
    }

    Repeater {
        model: Dictation.bars
        Rectangle {
            required property int index
            readonly property real at: index / (Dictation.bars - 1)
            readonly property real lit: Dictation.writing ? Math.max(0, 1 - Math.abs(at - wave.light) / 0.3) : 1
            anchors.verticalCenter: parent.verticalCenter
            width: wave.barWidth
            height: width + (wave.tallest - width) * (Dictation.levels[index] ?? 0)
            radius: width / 2
            color: Qt.rgba(Theme.violet.r + (Theme.accent.r - Theme.violet.r) * at,
                           Theme.violet.g + (Theme.accent.g - Theme.violet.g) * at,
                           Theme.violet.b + (Theme.accent.b - Theme.violet.b) * at, 1)
            opacity: 0.3 + 0.7 * lit
        }
    }
}
