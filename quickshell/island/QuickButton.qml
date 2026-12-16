import QtQuick
import qs
import qs.components

// Square-ish button with an icon and a label, for the dashboard.
Rectangle {
    id: btn
    property string glyph
    property string label
    property bool on: false
    signal clicked

    implicitHeight: 54
    radius: 14
    color: on ? Theme.accent : (area.containsMouse ? Theme.dim : Theme.surfaceHi)
    Behavior on color { Feedback {} }

    Column {
        anchors.centerIn: parent
        spacing: 5
        Icon {
            anchors.horizontalCenter: parent.horizontalCenter
            text: btn.glyph
            font.pixelSize: 14
            color: btn.on ? Theme.bg : Theme.text
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: btn.label
            color: btn.on ? Theme.bg : Theme.muted
            font.family: Theme.sans
            font.pixelSize: 10
            font.bold: true
        }
    }

    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: btn.clicked()
    }
}
