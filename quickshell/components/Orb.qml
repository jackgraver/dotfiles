import QtQuick
import qs

// The signature orb (the avatar).
Item {
    implicitWidth: 12
    implicitHeight: 12

    Image {
        anchors.fill: parent
        source: Theme.avatar
        sourceSize: Qt.size(width * 2, height * 2)
        smooth: true
    }
}
