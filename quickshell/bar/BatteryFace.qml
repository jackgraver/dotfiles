import QtQuick
import qs
import qs.components
import qs.services

// What the battery pill shows: a glyph and charge per device, hidden while unread
Row {
    spacing: 7

    component Reading: Row {
        id: reading
        property string glyph
        property int level
        property bool charging
        readonly property color tint: Battery.tint(level, charging)
        visible: level >= 0
        spacing: 5

        Icon {
            anchors.verticalCenter: parent.verticalCenter
            text: reading.glyph
            color: reading.tint
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: reading.level + "%"
            color: reading.tint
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
    }
}
