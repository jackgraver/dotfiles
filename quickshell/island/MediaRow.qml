import Quickshell.Services.Mpris
import Quickshell.Widgets
import QtQuick
import qs
import qs.components
import qs.services

// Cover art, title, artist, progress and controls for one player. Video gets wide art, and
// the time left.
Item {
    id: row
    property MprisPlayer player
    property int artSize: 96
    readonly property bool playing: player?.isPlaying ?? false

    readonly property string url: String(player?.metadata["xesam:url"] ?? "")
    readonly property string site: Streams.site(url)
    readonly property bool video: site !== ""
    readonly property string title: !player ? "Nothing playing" : player.trackTitle || "Unknown title"
    readonly property string subtitle: {
        if (!player) return "";
        const s = player.trackArtist || site || Streams.host(url) || player.identity;
        return s === title ? "" : s;
    }
    readonly property string timeLeft: {
        if (!video || !player?.lengthSupported || !(player.length > 0)) return "";
        const min = Math.ceil((player.length - player.position) / 60);
        return min < 1 ? "" : min < 60 ? min + " min left" : Math.floor(min / 60) + " h " + min % 60 + " min left";
    }

    ClippingRectangle {
        id: art
        width: row.video ? Math.round(row.artSize * 16 / 9) : row.artSize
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
            text: row.video ? "\uf008" : "\uf001"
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
            text: row.title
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
            text: row.subtitle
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

        Item {
            visible: row.player !== null
            width: parent.width
            height: controls.height

            Row {
                id: controls
                spacing: 22
                // A video site often has nothing to skip to: no dead buttons then
                readonly property bool skips: !row.video || (row.player?.canGoPrevious ?? false) || (row.player?.canGoNext ?? false)
                MediaButton {
                    glyph: ""
                    visible: controls.skips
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
                    visible: controls.skips
                    enabled: row.player?.canGoNext ?? false
                    onClicked: row.player.next()
                }
            }

            Text {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                visible: row.artSize >= 80
                text: row.timeLeft
                color: Theme.muted
                font.family: Theme.sans
                font.pixelSize: 12
            }
        }
    }
}
