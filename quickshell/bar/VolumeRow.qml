import Quickshell.Services.Pipewire
import QtQuick
import qs
import qs.components

// Mute toggle, draggable level and percentage for one Pipewire node.
Row {
    id: row
    property PwNode node
    property string glyph: ""
    property string mutedGlyph: ""
    readonly property bool muted: node?.audio?.muted ?? false
    readonly property real level: node?.audio?.volume || 0

    spacing: 10

    Icon {
        anchors.verticalCenter: parent.verticalCenter
        width: 16
        horizontalAlignment: Text.AlignHCenter
        text: row.muted ? row.mutedGlyph : row.glyph
        color: row.muted ? Theme.alert : muteArea.containsMouse ? Theme.accent : Theme.text
        Behavior on color { Feedback {} }
        MouseArea {
            id: muteArea
            anchors.fill: parent
            anchors.margins: -6
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: if (row.node?.audio) row.node.audio.muted = !row.muted
        }
    }
    Level {
        anchors.verticalCenter: parent.verticalCenter
        width: row.width - 16 - 36 - 2 * row.spacing
        draggable: true
        value: row.level
        dimmed: row.muted
        onMoved: v => { if (row.node?.audio) row.node.audio.volume = v; }
    }
    Text {
        anchors.verticalCenter: parent.verticalCenter
        width: 36
        horizontalAlignment: Text.AlignRight
        text: Math.round(row.level * 100) + "%"
        color: row.muted ? Theme.muted : Theme.text
        font.family: Theme.mono
        font.pixelSize: 12
    }
}
