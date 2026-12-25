import Quickshell.Hyprland
import Quickshell.Widgets
import QtQuick
import qs
import qs.components
import qs.services

// A screenshot just taken: already copied; click it to edit, or save it as a file.
Stage {
    id: card
    name: "shot"
    wanted: shown
    body: 100
    height: 86

    property bool shown: false
    onShownChanged: if (!shown) time.stop()

    Connections {
        target: Shot
        function onTaken() {
            // Not over a tool, and on the screen it was taken from
            if (card.isl.opened !== "" && card.isl.opened !== "dash") return;
            if (Hyprland.focusedMonitor?.name !== card.isl.screenName) return;
            card.isl.close();
            card.shown = true;
            card.isl.bump();
            time.start(Motion.shotShown);
        }
    }
    function drop() { shown = false; }
    function click() {
        Shot.edit();
        shown = false;
        return true;
    }
    function report() { return { shotSaved: Shot.saved, shotPicking: Shot.picking, shot: Shot.last }; }

    ClippingRectangle {
        id: thumb
        width: 128
        height: 72
        radius: 10
        color: Theme.surfaceHi

        Image {
            anchors.fill: parent
            source: Shot.last ? "file://" + Shot.last.path : ""
            sourceSize: Qt.size(256, 256)
            fillMode: Image.PreserveAspectFit
            asynchronous: true
        }
    }

    Column {
        anchors {
            left: thumb.right
            leftMargin: 14
            right: buttons.left
            rightMargin: 12
            verticalCenter: thumb.verticalCenter
        }
        spacing: 3
        Text {
            width: parent.width
            text: Shot.error !== "" ? Shot.error : Shot.saved ? "Saved" : "Copied"
            color: Shot.error !== "" ? Theme.alert : Theme.text
            font.family: Theme.sans
            font.pixelSize: 14
            font.bold: true
            wrapMode: Text.WordWrap
        }
        Text {
            width: parent.width
            visible: Shot.last !== null
            text: Shot.saved ? "Pictures/Screenshots" : `${Shot.last?.w} × ${Shot.last?.h}`
            color: Theme.muted
            font.family: Theme.sans
            font.pixelSize: 12
            elide: Text.ElideRight
        }
    }

    Row {
        id: buttons
        anchors.right: parent.right
        anchors.verticalCenter: thumb.verticalCenter
        spacing: 8
        QuickButton {
            width: 58
            glyph: "\uf304"
            label: "Edit"
            onClicked: card.click()
        }
        QuickButton {
            width: 58
            glyph: Shot.saved ? "\uf00c" : "\uf019"
            label: "Save"
            on: Shot.saved
            onClicked: Shot.save()
        }
    }

    Countdown {
        id: time
        anchors.bottom: parent.bottom
        width: parent.width
        held: card.isl.hovered || !card.active
        onEnded: card.shown = false
    }
}
