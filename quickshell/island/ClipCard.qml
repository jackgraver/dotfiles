import Quickshell
import QtQuick
import qs
import qs.components
import qs.services

// Things copied before (services/Clipboard.qml). Enter pastes the chosen one into the
// window you were in; Shift+Enter only copies it. Typing filters the list.
Stage {
    id: picker
    name: "clip"
    summoned: true
    quick: true
    islandW: 560
    body: implicitHeight + 20

    readonly property alias text: field.text
    readonly property int rows: 7
    readonly property int rowH: 34
    implicitHeight: list.y + list.height + 8 + hint.height

    function report() { return ({ clip: results, clipSel: sel }); }
    function open() {
        field.text = "";
        sel = 0;
        field.forceActiveFocus();
    }

    readonly property var results: {
        const q = field.text.toLowerCase();
        return Clipboard.items.filter(t => t.toLowerCase().includes(q)).slice(0, rows);
    }
    property int sel: 0
    onResultsChanged: sel = Math.min(sel, Math.max(0, results.length - 1))

    function choose(i, copyOnly) {
        const t = results[i];
        if (t === undefined) return;
        if (copyOnly) Clipboard.copy(t);
        else Clipboard.paste(t);
        isl.close();
    }
    function move(step) {
        if (results.length > 0) sel = (sel + step + results.length) % results.length;
    }

    // ---- look -----------------------------------------------------------------
    Rectangle {
        id: box
        width: parent.width
        height: 34
        radius: 12
        color: Theme.surfaceHi

        Icon {
            id: glyph
            x: 13
            anchors.verticalCenter: parent.verticalCenter
            width: 14
            text: "\uf0ea"
            color: Theme.accent
            font.pixelSize: 12
        }

        TextInput {
            id: field
            anchors {
                left: glyph.right
                leftMargin: 9
                right: parent.right
                rightMargin: 13
                verticalCenter: parent.verticalCenter
            }
            color: Theme.text
            selectionColor: Theme.accentDeep
            selectedTextColor: Theme.bg
            font.family: Theme.sans
            font.pixelSize: 14
            clip: true

            onTextEdited: picker.sel = 0

            Keys.onPressed: e => {
                const ctrl = e.modifiers & Qt.ControlModifier;
                if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) picker.choose(picker.sel, !!(e.modifiers & Qt.ShiftModifier));
                else if (e.key === Qt.Key_Escape) picker.isl.close();
                else if (e.key === Qt.Key_Delete && (e.modifiers & Qt.ShiftModifier)) Clipboard.forget(picker.results[picker.sel]);
                else if (e.key === Qt.Key_Down || e.key === Qt.Key_Tab || (ctrl && e.key === Qt.Key_N)) picker.move(1);
                else if (e.key === Qt.Key_Up || e.key === Qt.Key_Backtab || (ctrl && e.key === Qt.Key_P)) picker.move(-1);
                else return;
                e.accepted = true;
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: "copied before"
                color: Theme.muted
                font: field.font
                visible: field.text === ""
            }
        }
    }

    // Always room for every row, so the island holds still while the list changes
    Column {
        id: list
        anchors.top: box.bottom
        anchors.topMargin: 8
        width: parent.width
        height: picker.rows * picker.rowH

        Repeater {
            model: ScriptModel { values: picker.results }

            Rectangle {
                id: row
                required property string modelData
                required property int index
                readonly property bool chosen: index === picker.sel
                readonly property bool current: modelData === Clipboard.items[0]
                width: list.width
                height: picker.rowH
                radius: 10
                color: chosen ? Theme.dim : "transparent"
                Behavior on color { Feedback {} }

                Text {
                    anchors {
                        left: parent.left
                        leftMargin: 12
                        right: tag.left
                        rightMargin: 10
                        verticalCenter: parent.verticalCenter
                    }
                    // One line: line breaks shown as ⏎, runs of spaces as one
                    text: row.modelData.slice(0, 300).trim().replace(/\s*\n\s*/g, "  ⏎  ").replace(/[ \t]+/g, " ")
                    textFormat: Text.PlainText
                    color: Theme.text
                    font.family: Theme.mono
                    font.pixelSize: 12
                    font.bold: row.chosen
                    elide: Text.ElideRight
                }
                Text {
                    id: tag
                    anchors {
                        right: parent.right
                        rightMargin: 12
                        verticalCenter: parent.verticalCenter
                    }
                    width: row.current ? implicitWidth : 0
                    text: "now"
                    visible: row.current
                    color: Theme.accent
                    font.family: Theme.sans
                    font.pixelSize: 10
                    font.bold: true
                }

                MouseArea {
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    // Moving, not entering: the list changing under a still pointer keeps the choice
                    onPositionChanged: picker.sel = row.index
                    onClicked: picker.choose(row.index)
                }
            }
        }
    }

    Text {
        anchors.centerIn: list
        visible: picker.results.length === 0
        text: Clipboard.items.length === 0 ? "Nothing copied yet" : "Nothing copied matches"
        color: Theme.muted
        font.family: Theme.sans
        font.pixelSize: 12
    }

    Text {
        id: hint
        anchors {
            top: list.bottom
            topMargin: 8
            horizontalCenter: parent.horizontalCenter
        }
        text: "↵ paste      ⇧↵ copy      ↑↓ choose      ⇧del forget      esc close"
        color: Theme.muted
        font.family: Theme.sans
        font.pixelSize: 10
    }
}
