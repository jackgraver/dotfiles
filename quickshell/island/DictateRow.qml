import QtQuick
import qs

// Dictation next to the clock, for while a tool or the dashboard has the island's body
// (DictateCard otherwise).
Row {
    spacing: 8

    Rectangle { width: 1; height: 12; color: Theme.dim; anchors.verticalCenter: parent.verticalCenter }
    Waveform { anchors.verticalCenter: parent.verticalCenter }
}
