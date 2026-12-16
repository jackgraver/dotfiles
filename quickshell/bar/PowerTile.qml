import QtQuick
import qs
import qs.components

// A big square button for the power panel. Hover lifts it and lights the icon (the
// warning colour for the ones that ask twice); pressing sinks it; armed fills it
// with the warning colour, and a bar along the bottom runs down the time left to
// confirm.
Rectangle {
    id: tile
    property string name
    property string glyph
    property string label
    property bool drastic: false
    property var command
    property bool armed: false
    signal clicked
    readonly property bool hot: area.containsMouse

    width: 88
    height: 80
    radius: 14
    color: armed ? Theme.alert : area.pressed ? Theme.dim : hot ? Theme.dim : Theme.surfaceHi
    Behavior on color { Feedback {} }
    scale: area.pressed ? 0.96 : 1
    Behavior on scale { NumberAnimation { duration: Motion.feedback; easing.type: Motion.ease } }

    Column {
        anchors.centerIn: parent
        spacing: 9
        Icon {
            anchors.horizontalCenter: parent.horizontalCenter
            text: tile.glyph
            font.pixelSize: 22
            color: tile.armed ? Theme.bg : !tile.hot ? Theme.text : tile.drastic ? Theme.alert : Theme.accent
            Behavior on color { Feedback {} }
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: tile.armed ? "Click again" : tile.label
            color: tile.armed ? Theme.bg : tile.hot ? Theme.text : Theme.muted
            Behavior on color { Feedback {} }
            font.family: Theme.sans
            font.pixelSize: 11
            font.bold: true
        }
    }

    // Time left to confirm
    Rectangle {
        id: countdown
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 7
        anchors.horizontalCenter: parent.horizontalCenter
        property real remaining: 0
        width: (parent.width - 28) * remaining
        height: 3
        radius: 1.5
        color: Theme.bg
        opacity: 0.45
        visible: tile.armed
        NumberAnimation on remaining {
            running: tile.armed
            from: 1
            to: 0
            duration: Motion.confirmWindow
        }
    }

    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: tile.clicked()
    }
}
