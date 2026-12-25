import QtQuick
import qs

// A rounded chip for the right side of the bar. Put content inside; it sizes to it.
// Set active while the pill's panel is open.
Rectangle {
    id: pill
    default property alias content: row.data
    property alias hovered: mouse.containsMouse
    property bool active: false
    signal clicked(var mouse)
    signal wheel(var wheel)

    implicitWidth: row.implicitWidth + 22
    implicitHeight: Theme.pillHeight
    radius: height / 2
    color: active ? Theme.dim : mouse.containsMouse ? Theme.surfaceHi : Theme.surface
    Behavior on color { Feedback {} }

    Row {
        id: row
        anchors.centerIn: parent
        spacing: 7
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        // To the screen's edge above, and as far below
        anchors.topMargin: -(Theme.barHeight - Theme.pillHeight) / 2
        anchors.bottomMargin: anchors.topMargin
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        onClicked: m => pill.clicked(m)
        onWheel: w => pill.wheel(w)
    }
}
