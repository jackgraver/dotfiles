import QtQuick

// The signature orb (the avatar). Set glowing to make it breathe.
Item {
    id: orb
    property bool glowing: false
    implicitWidth: 12
    implicitHeight: 12

    // Soft halo behind it while glowing
    Rectangle {
        anchors.centerIn: parent
        width: parent.width * 2
        height: width
        radius: width / 2
        color: Theme.accent
        opacity: orb.glowing ? 0.18 * pulse.value : 0
        Behavior on opacity { NumberAnimation { duration: 300 } }
    }

    Image {
        anchors.fill: parent
        source: Theme.avatar
        sourceSize: Qt.size(width * 2, height * 2)
        smooth: true
        scale: 1 + (orb.glowing ? 0.12 * pulse.value : 0)
    }

    Item {
        id: pulse
        visible: false
        property real value: 0
        SequentialAnimation on value {
            running: orb.glowing && orb.visible
            loops: Animation.Infinite
            NumberAnimation { to: 1; duration: 900; easing.type: Easing.InOutSine }
            NumberAnimation { to: 0; duration: 900; easing.type: Easing.InOutSine }
        }
    }
}
