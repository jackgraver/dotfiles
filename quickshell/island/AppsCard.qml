import Quickshell
import Quickshell.Io
import Quickshell.Widgets
import QtQuick
import qs
import qs.components
import qs.services
import "match.js" as Match

// Find an app and open it. Ranked by match (island/match.js), then by how often each
// app is opened here. Typing > first switches to running a command.
Stage {
    id: launcher
    name: "apps"
    summoned: true
    quick: true
    islandW: 560
    body: implicitHeight + 20

    readonly property alias text: field.text
    readonly property int rows: 7
    readonly property int rowH: 34
    implicitHeight: list.y + list.height + 8 + hint.height

    function report() { return ({ appsText: text, apps: results.map(a => a.name), appsSel: sel }); }
    function open() {
        field.text = "";
        sel = 0;
        field.forceActiveFocus();
    }

    readonly property var apps: DesktopEntries.applications.values
        .filter(e => !e.noDisplay)
        .map(e => ({
            key: e.id,
            name: e.name,
            also: [e.genericName, (e.command[0] ?? "").split("/").pop(), ...e.keywords].filter(a => a),
            entry: e
        }))
    readonly property var results: Match.rank(apps, field.text, counts, rows)
    property int sel: 0

    function launch(i) {
        const app = results[i];
        if (!app) return;
        counts[app.key] = (counts[app.key] ?? 0) + 1;
        if (!TestMode.on) store.setText(JSON.stringify(counts));
        // execute() starts terminal programs without a terminal
        if (app.entry.runInTerminal)
            Quickshell.execDetached({ command: ["foot", ...app.entry.command], workingDirectory: app.entry.workingDirectory });
        else app.entry.execute();
        isl.close();
    }
    function move(step) {
        if (results.length > 0) sel = (sel + step + results.length) % results.length;
    }

    // ---- launch counts ------------------------------------------------------
    property var counts: ({})
    FileView {
        id: store
        path: Quickshell.statePath("launch-counts.json")
        onLoaded: {
            try { launcher.counts = JSON.parse(text()); } catch (e) { launcher.counts = {}; }
        }
        onLoadFailed: error => { if (error === FileViewError.FileNotFound) launcher.counts = {}; }
    }
    Connections {
        target: TestMode
        function onEnded() { store.reload(); }
    }

    // ---- look -----------------------------------------------------------------
    Rectangle {
        id: box
        width: parent.width
        height: 34
        radius: 12
        color: Theme.surfaceHi

        Icon {
            id: glass
            x: 13
            anchors.verticalCenter: parent.verticalCenter
            width: 14
            text: "\uf002"
            color: Theme.accent
            font.pixelSize: 12
        }

        TextInput {
            id: field
            anchors {
                left: glass.right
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

            onTextEdited: launcher.sel = 0

            Keys.onPressed: e => {
                const ctrl = e.modifiers & Qt.ControlModifier;
                if (e.text === ">" && field.text === "") launcher.isl.toggle("run");
                else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) launcher.launch(launcher.sel);
                else if (e.key === Qt.Key_Escape) launcher.isl.close();
                else if (e.key === Qt.Key_Down || e.key === Qt.Key_Tab || (ctrl && e.key === Qt.Key_N)) launcher.move(1);
                else if (e.key === Qt.Key_Up || e.key === Qt.Key_Backtab || (ctrl && e.key === Qt.Key_P)) launcher.move(-1);
                else return;
                e.accepted = true;
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: "open an app"
                color: Theme.muted
                font: field.font
                visible: field.text === ""
            }
        }
    }

    // Always room for every row, so the island holds still while typing changes the list
    Column {
        id: list
        anchors.top: box.bottom
        anchors.topMargin: 8
        width: parent.width
        height: launcher.rows * launcher.rowH

        Repeater {
            model: launcher.results

            Rectangle {
                id: row
                required property var modelData
                required property int index
                readonly property bool chosen: index === launcher.sel
                width: list.width
                height: launcher.rowH
                radius: 10
                color: chosen ? Theme.dim : "transparent"
                Behavior on color { Feedback {} }

                IconImage {
                    id: appIcon
                    x: 10
                    anchors.verticalCenter: parent.verticalCenter
                    implicitSize: 22
                    source: Quickshell.iconPath(row.modelData.entry.icon, "application-x-executable")
                    asynchronous: true
                }
                Text {
                    id: appName
                    anchors {
                        left: appIcon.right
                        leftMargin: 12
                        verticalCenter: parent.verticalCenter
                    }
                    width: Math.min(implicitWidth, parent.width * 0.55)
                    text: row.modelData.name
                    color: Theme.text
                    font.family: Theme.sans
                    font.pixelSize: 13
                    font.bold: row.chosen
                    elide: Text.ElideRight
                }
                Text {
                    anchors {
                        left: appName.right
                        leftMargin: 10
                        right: parent.right
                        rightMargin: 12
                        verticalCenter: parent.verticalCenter
                    }
                    text: row.modelData.entry.genericName || row.modelData.entry.comment
                    color: Theme.muted
                    font.family: Theme.sans
                    font.pixelSize: 11
                    elide: Text.ElideRight
                }

                MouseArea {
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    // Moving, not entering: the list changing under a still pointer keeps the choice
                    onPositionChanged: launcher.sel = row.index
                    onClicked: launcher.launch(row.index)
                }
            }
        }
    }

    Text {
        anchors.centerIn: list
        visible: launcher.results.length === 0
        text: "No app matches. Type > first to run it as a command."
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
        text: "↵ open      ↑↓ choose      > run a command      esc close"
        color: Theme.muted
        font.family: Theme.sans
        font.pixelSize: 10
    }
}
