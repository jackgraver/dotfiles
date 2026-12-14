import QtQuick

// A thin level bar (0-1). Set draggable to let the user change it; listen to moved(value).
Item {
    id: level
    property real value: 0
    property bool dimmed: false
    property bool draggable: false
    signal moved(real value)

    implicitHeight: draggable ? 16 : 6

    Rectangle {
        id: track
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width
        height: 6
        radius: 3
        color: Theme.dim

        Rectangle {
            width: track.width * Math.max(0, Math.min(1, level.value))
            height: parent.height
            radius: 3
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0; color: level.dimmed ? Theme.muted : Theme.violet }
                GradientStop { position: 1; color: level.dimmed ? Theme.muted : Theme.accent }
            }
            Behavior on width {
                enabled: !drag.pressed
                SpringAnimation { spring: 5; damping: 0.5; epsilon: 0.3 }
            }
        }
    }

    Rectangle {
        visible: level.draggable
        x: track.width * Math.max(0, Math.min(1, level.value)) - width / 2
        anchors.verticalCenter: parent.verticalCenter
        width: drag.pressed || drag.containsMouse ? 14 : 10
        height: width
        radius: width / 2
        color: Theme.text
        Behavior on width { NumberAnimation { duration: 120 } }
    }

    MouseArea {
        id: drag
        anchors.fill: parent
        enabled: level.draggable
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        function set(x) { level.moved(Math.max(0, Math.min(1, x / width))); }
        onPressed: m => set(m.x)
        onPositionChanged: m => { if (pressed) set(m.x); }
    }
}
