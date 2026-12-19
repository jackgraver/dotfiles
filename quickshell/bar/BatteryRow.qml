import QtQuick
import qs
import qs.components
import qs.services

// One device in the battery panel: name and charge, a level bar, and a status line
Column {
    id: row
    property string glyph
    property string name
    property int level: -1
    property bool charging: false
    property string status

    readonly property bool off: level < 0
    readonly property color tint: off ? Theme.muted : Battery.tint(level, charging)

    spacing: 6

    Item {
        width: parent.width
        height: 18

        Icon {
            id: icon
            anchors.verticalCenter: parent.verticalCenter
            width: 16
            horizontalAlignment: Text.AlignHCenter
            text: row.glyph
            color: row.tint
        }
        Text {
            anchors.left: icon.right
            anchors.leftMargin: 6
            anchors.right: pct.left
            anchors.rightMargin: 10
            anchors.verticalCenter: parent.verticalCenter
            text: row.name
            elide: Text.ElideRight
            color: row.off ? Theme.muted : Theme.text
            font.family: Theme.sans
            font.pixelSize: 12
        }
        Text {
            id: pct
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            text: row.off ? "off" : row.level + "%"
            color: row.tint
            font.family: Theme.mono
            font.pixelSize: 12
        }
    }
    Level {
        width: parent.width
        value: row.off ? 0 : row.level / 100
        dimmed: row.off
        tint: row.charging || row.level <= Battery.warn ? row.tint : "transparent"
    }
    Text {
        visible: text !== ""
        width: parent.width
        text: row.status
        elide: Text.ElideRight
        color: row.charging ? Theme.cyan : Theme.muted
        font.family: Theme.sans
        font.pixelSize: 11
    }
}
