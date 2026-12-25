import QtQuick
import qs

// A thin level bar (0-1). Set draggable to let the user change it; listen to moved(value).
// Set tint for a solid fill in place of the accent gradient.
Item {
    id: level
    property real value: 0
    property bool dimmed: false
    property color tint: "transparent"
    property bool draggable: false
    signal moved(real value)

    // Eases toward value when it changes, but starts filled in rather than growing from 0
    property real shown: Math.max(0, Math.min(1, isFinite(value) ? value : 0))
    Behavior on shown {
        enabled: !drag.pressed
        Spring { preset: Motion.track }
    }

    implicitHeight: draggable ? 16 : 6

    Rectangle {
        id: track
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width
        height: 6
        radius: 3
        color: Theme.dim

        Rectangle {
            width: track.width * level.shown
            height: parent.height
            radius: 3
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0; color: level.dimmed ? Theme.muted : level.tint.a > 0 ? level.tint : Theme.violet }
                GradientStop { position: 1; color: level.dimmed ? Theme.muted : level.tint.a > 0 ? level.tint : Theme.accent }
            }
        }
    }

    Rectangle {
        visible: level.draggable
        x: track.width * level.shown - width / 2
        anchors.verticalCenter: parent.verticalCenter
        width: drag.pressed || drag.containsMouse ? 14 : 10
        height: width
        radius: width / 2
        color: Theme.text
        Behavior on width { NumberAnimation { duration: Motion.feedback; easing.type: Motion.ease } }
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
