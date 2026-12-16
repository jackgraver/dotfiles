import QtQuick
import qs
import qs.components

// Play/pause/skip button for the media card.
Icon {
    id: btn
    property string glyph
    signal clicked

    text: glyph
    font.pixelSize: 15
    color: !enabled ? Theme.dim : (area.containsMouse ? Theme.accent : Theme.text)
    Behavior on color { Feedback {} }

    MouseArea {
        id: area
        anchors.fill: parent
        anchors.margins: -6
        hoverEnabled: true
        enabled: btn.enabled
        cursorShape: Qt.PointingHandCursor
        onClicked: btn.clicked()
    }
}
