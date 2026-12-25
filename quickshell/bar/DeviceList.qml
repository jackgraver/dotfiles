import Quickshell.Services.Pipewire
import QtQuick
import qs
import qs.components

// The current device; click it to pick another from the rest.
Column {
    id: list
    property var nodes: []
    property PwNode current
    property bool expanded: false
    signal picked(PwNode node)

    readonly property var others: nodes.filter(n => n !== current)

    function label(n) { return n ? (n.description || n.nickname || n.name) : "None"; }

    spacing: 2

    component Choice: Rectangle {
        id: choice
        property string text
        property string glyph
        property bool chosen: false
        signal clicked

        width: list.width
        height: 28
        radius: 8
        color: area.containsMouse ? Theme.surfaceHi : "transparent"
        Behavior on color { Feedback {} }

        Text {
            anchors {
                left: parent.left
                leftMargin: 8
                right: mark.left
                rightMargin: 8
                verticalCenter: parent.verticalCenter
            }
            text: choice.text
            textFormat: Text.PlainText
            elide: Text.ElideRight
            color: choice.chosen ? Theme.text : Theme.muted
            font.family: Theme.sans
            font.pixelSize: 12
        }
        Icon {
            id: mark
            anchors.right: parent.right
            anchors.rightMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            font.pixelSize: 10
            text: choice.glyph
            color: Theme.muted
        }
        MouseArea {
            id: area
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: list.others.length > 0 || !choice.chosen ? Qt.PointingHandCursor : Qt.ArrowCursor
            onClicked: choice.clicked()
        }
    }

    Choice {
        text: list.label(list.current)
        chosen: true
        glyph: list.others.length === 0 ? "" : list.expanded ? "" : ""
        onClicked: if (list.others.length > 0) list.expanded = !list.expanded
    }

    // The panel springs to fit this; the list itself just appears
    Column {
        width: list.width
        visible: list.expanded
        spacing: 2
        opacity: list.expanded ? 1 : 0
        Behavior on opacity { Fade {} }

        Repeater {
            model: list.others

            Choice {
                required property PwNode modelData
                text: list.label(modelData)
                onClicked: {
                    list.expanded = false;
                    list.picked(modelData);
                }
            }
        }
    }
}
