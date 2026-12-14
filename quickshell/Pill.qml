import QtQuick

// A rounded chip for the right side of the bar. Put content inside; it sizes to it.
Rectangle {
    id: pill
    default property alias content: row.data
    property alias hovered: mouse.containsMouse
    signal clicked(var mouse)
    signal wheel(var wheel)

    implicitWidth: row.implicitWidth + 22
    implicitHeight: Theme.pillHeight
    radius: height / 2
    color: mouse.containsMouse ? Theme.surfaceHi : Theme.surface
    Behavior on color { ColorAnimation { duration: 120 } }

    Row {
        id: row
        anchors.centerIn: parent
        spacing: 7
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        onClicked: m => pill.clicked(m)
        onWheel: w => pill.wheel(w)
    }
}
