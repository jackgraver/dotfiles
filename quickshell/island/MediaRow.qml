import Quickshell.Services.Mpris
import Quickshell.Widgets
import QtQuick
import qs
import qs.components

// Cover art, title, artist, progress and controls for one player.
Item {
    id: row
    property MprisPlayer player
    property int artSize: 96
    readonly property bool playing: player?.isPlaying ?? false

    ClippingRectangle {
        id: art
        width: row.artSize
        height: row.artSize
        anchors.verticalCenter: parent.verticalCenter
        radius: Math.round(row.artSize / 7)
        color: Theme.surfaceHi

        Image {
            id: cover
            anchors.fill: parent
            source: row.player?.trackArtUrl ?? ""
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            visible: status === Image.Ready
        }
        Icon {
            anchors.centerIn: parent
            text: ""
            color: Theme.muted
            visible: cover.status === Image.Null || cover.status === Image.Error
        }
    }

    Column {
        anchors {
            left: art.right
            leftMargin: 14
            right: parent.right
            verticalCenter: parent.verticalCenter
        }
        spacing: 4

        Text {
            width: parent.width
            text: row.player ? (row.player.trackTitle || "Unknown title") : "Nothing playing"
            textFormat: Text.PlainText
            maximumLineCount: 1
            color: row.player ? Theme.text : Theme.muted
            font.family: Theme.sans
            font.pixelSize: 14
            font.bold: true
            elide: Text.ElideRight
        }
        Text {
            width: parent.width
            text: row.player ? (row.player.trackArtist || row.player.identity) : ""
            textFormat: Text.PlainText
            maximumLineCount: 1
            color: Theme.muted
            font.family: Theme.sans
            font.pixelSize: 12
            elide: Text.ElideRight
            visible: text !== ""
        }

        Item { width: 1; height: 4; visible: row.artSize >= 80 }

        Level {
            width: parent.width
            visible: row.artSize >= 80 && (row.player?.lengthSupported ?? false)
            value: row.player && row.player.length > 0 ? row.player.position / row.player.length : 0
        }

        Item { width: 1; height: 2 }

        Row {
            visible: row.player !== null
            spacing: 22
            MediaButton {
                glyph: ""
                enabled: row.player?.canGoPrevious ?? false
                onClicked: row.player.previous()
            }
            MediaButton {
                glyph: row.playing ? "" : ""
                enabled: row.player?.canTogglePlaying ?? false
                onClicked: row.player.togglePlaying()
            }
            MediaButton {
                glyph: ""
                enabled: row.player?.canGoNext ?? false
                onClicked: row.player.next()
            }
        }
    }
}
