import QtQuick
import qs
import qs.components
import qs.services

// What the battery pill shows: a glyph and charge per device, greyed with a
// broken link while it's off, or a warning sign when it's there but can't be read
Row {
    spacing: 7

    component Reading: Row {
        id: reading
        property string glyph
        property int level
        property bool charging
        property bool unreadable: false
        readonly property bool off: level < 0
        readonly property color tint: off ? Theme.muted : Battery.tint(level, charging)
        anchors.verticalCenter: parent.verticalCenter
        spacing: 5

        Icon {
            anchors.verticalCenter: parent.verticalCenter
            text: reading.glyph
            color: reading.tint
        }
        Icon {
            anchors.verticalCenter: parent.verticalCenter
            visible: reading.off
            text: reading.unreadable ? Battery.warning : Battery.unlinked
            color: Theme.muted
            font.pixelSize: 10
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: reading.level + "%"
            color: reading.tint
            visible: !reading.off
            font.family: Theme.mono
            font.pixelSize: 12
        }
        Icon {
            anchors.verticalCenter: parent.verticalCenter
            visible: reading.charging
            text: Battery.bolt
            color: Theme.cyan
            font.pixelSize: 10
        }
    }

    Reading {
        glyph: Battery.mouseGlyph
        level: Battery.mouseLevel
        charging: Battery.mouseCharging
    }
    Reading {
        glyph: Battery.headsetGlyph
        level: Battery.headsetLevel
        charging: Battery.headsetCharging
        unreadable: Battery.headsetUnreadable
    }
}
