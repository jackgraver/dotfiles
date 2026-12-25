import QtQuick
import qs

// The line that runs out under something shown for a while. start(ms) fills it;
// `held` stops the clock; ended() comes when the time is up, not when it's stopped.
Item {
    id: line
    property bool held: false
    property real remaining: 1
    signal ended

    function start(ms) {
        run.stop();
        remaining = 1;
        run.duration = ms;
        run.start();
    }
    function stop() { run.stop(); }

    height: 2

    NumberAnimation {
        id: run
        target: line
        property: "remaining"
        to: 0
        paused: running && line.held
    }
    onRemainingChanged: if (remaining <= 0.001) ended()

    Rectangle {
        anchors.horizontalCenter: parent.horizontalCenter
        width: parent.width * line.remaining
        height: parent.height
        radius: 1
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0; color: Theme.violet }
            GradientStop { position: 1; color: Theme.accent }
        }
    }
}
