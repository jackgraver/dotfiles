import Quickshell
import Quickshell.Io
import QtQuick
import qs
import qs.components
import qs.services
import "calc.js" as Calc

// Type a command and run it. Enter opens it in a floating terminal, so sudo can ask
// for the password; Shift+Enter runs it right here and shows the output under the
// field (it keeps the command, so Enter can still send it to a terminal after).
// sudo commands always go to the terminal. Maths (2+3*4) shows its answer as you type,
// and Enter copies the answer instead of running anything.
// ↑/↓ (or Ctrl+P/N) recall past commands.
Card {
    id: run

    signal done
    readonly property alias text: field.text
    readonly property string answer: Calc.evaluate(field.text)
    readonly property bool hasOutput: ran !== ""
    implicitHeight: hasOutput ? outputBox.y + outputBox.height : 54

    function open() {
        field.text = "";
        back = -1;
        // A command still running keeps its output on show, to check on it
        if (!proc.running) {
            ran = "";
            output = "";
        }
        field.forceActiveFocus();
    }

    function launch(here) {
        const cmd = field.text.trim();
        if (cmd === "") return;
        remember(cmd);
        if (answer !== "") {
            Clipboard.copy(answer);
            done();
            return;
        }
        // sudo asks for a password, which only a terminal can give it
        if (here && !/^(sudo|sudoedit|doas)(\s|$)/.test(cmd)) {
            proc.running = false;
            output = "";
            exitCode = -1;
            ran = cmd;
            proc.command = ["bash", "-c", 'exec 2>&1; bash -lc "$1"', "run", cmd];
            proc.running = true;
            field.selectAll();
            return;
        }
        // Shown dimmed at the top, as if typed. --hold leaves a shell open afterwards.
        Quickshell.execDetached(["kitty", "--class", "island-run", "--hold", "bash", "-ic",
            'printf "\\e[2m$ %s\\e[0m\\n" "$1"; eval "$1"', "run", cmd]);
        done();
    }

    // ---- running here -------------------------------------------------------
    property string ran: ""
    property string output: ""
    property int exitCode: -1      // -1 while running
    readonly property int keepLines: 400

    Process {
        id: proc
        stdout: SplitParser {
            onRead: line => {
                const lines = (run.output + line + "\n").split("\n");
                run.output = lines.slice(-run.keepLines - 1).join("\n");
            }
        }
        onExited: code => run.exitCode = code
    }

    // ---- history (newest last) ----------------------------------------------
    property var history: []
    property int back: -1          // how many steps back ↑ has gone; -1 is the line being typed
    property string typed: ""

    FileView {
        id: store
        path: Quickshell.statePath("run-history.json")
        onLoaded: {
            try { run.history = JSON.parse(text()); } catch (e) { run.history = []; }
        }
        // No file yet is no history: also what a test's commands go back to
        onLoadFailed: error => { if (error === FileViewError.FileNotFound) run.history = []; }
    }
    function remember(cmd) {
        history = history.filter(c => c !== cmd).concat([cmd]).slice(-200);
        if (!TestMode.on) store.setText(JSON.stringify(history));
    }
    Connections {
        target: TestMode
        function onOnChanged() { if (!TestMode.on) store.reload(); }
    }
    function recall(step) {
        const next = Math.max(-1, Math.min(history.length - 1, back + step));
        if (next === back) return;
        if (back === -1) typed = field.text;
        back = next;
        field.text = back === -1 ? typed : history[history.length - 1 - back];
        field.cursorPosition = field.text.length;
    }

    // ---- look -----------------------------------------------------------------
    Rectangle {
        id: box
        width: parent.width
        height: 34
        radius: 12
        color: Theme.surfaceHi

        Text {
            id: prompt
            x: 13
            anchors.verticalCenter: parent.verticalCenter
            text: "›"
            color: Theme.accent
            font.family: Theme.mono
            font.pixelSize: 17
            font.bold: true
        }

        TextInput {
            id: field
            anchors {
                left: prompt.right
                leftMargin: 9
                right: parent.right
                rightMargin: run.answer !== "" ? result.width + 22 : 13
                verticalCenter: parent.verticalCenter
            }
            color: Theme.text
            selectionColor: Theme.accentDeep
            selectedTextColor: Theme.bg
            font.family: Theme.mono
            font.pixelSize: 13
            clip: true

            onTextEdited: run.back = -1

            Keys.onPressed: e => {
                const ctrl = e.modifiers & Qt.ControlModifier;
                if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) run.launch(!!(e.modifiers & Qt.ShiftModifier));
                else if (e.key === Qt.Key_Escape) run.done();
                else if (e.key === Qt.Key_Up || (ctrl && e.key === Qt.Key_P)) run.recall(1);
                else if (e.key === Qt.Key_Down || (ctrl && e.key === Qt.Key_N)) run.recall(-1);
                else return;
                e.accepted = true;
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: "run a command, or do some maths"
                color: Theme.muted
                font: field.font
                visible: field.text === ""
            }
        }

        Text {
            id: result
            anchors {
                right: parent.right
                rightMargin: 13
                verticalCenter: parent.verticalCenter
            }
            width: Math.min(implicitWidth, parent.width / 2)
            text: "= " + run.answer
            visible: run.answer !== ""
            color: Theme.accent
            font.family: Theme.mono
            font.pixelSize: 13
            font.bold: true
            elide: Text.ElideRight
        }
    }

    Text {
        id: hint
        anchors {
            top: box.bottom
            topMargin: 7
            horizontalCenter: parent.horizontalCenter
        }
        text: run.answer !== "" ? "↵ copy the answer      ↑↓ history      esc close"
            : "↵ terminal      ⇧↵ here      ↑↓ history      esc close"
        color: Theme.muted
        font.family: Theme.sans
        font.pixelSize: 10
    }

    // ---- output of a command run here -----------------------------------------
    Rectangle {
        id: outputBox
        anchors.top: hint.bottom
        anchors.topMargin: 10
        width: parent.width
        height: 200
        radius: 12
        color: Theme.bg
        visible: run.hasOutput

        Text {
            id: ranLine
            anchors { left: parent.left; right: status.left; top: parent.top; margins: 12; rightMargin: 12 }
            text: "$ " + run.ran
            color: Theme.muted
            font.family: Theme.mono
            font.pixelSize: 11
            elide: Text.ElideRight
        }
        Text {
            id: status
            anchors { right: parent.right; top: parent.top; margins: 12 }
            text: run.exitCode === -1 ? "running…"
                : run.exitCode === 0 ? "done" : "exit " + run.exitCode
            color: run.exitCode === -1 ? Theme.muted
                : run.exitCode === 0 ? Theme.accent : Theme.alert
            font.family: Theme.mono
            font.pixelSize: 11
            font.bold: run.exitCode > 0
        }

        Flickable {
            id: scroll
            anchors { left: parent.left; right: parent.right; top: ranLine.bottom; bottom: parent.bottom; margins: 12; topMargin: 8 }
            contentHeight: out.height
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            // Follow the end while output arrives, unless scrolled up to read
            property bool atEnd: true
            onMovementEnded: atEnd = contentY >= contentHeight - height - 4
            onContentHeightChanged: if (atEnd) contentY = Math.max(0, contentHeight - height)

            Text {
                id: out
                width: scroll.width
                text: run.output === "" && run.exitCode !== -1 ? "(no output)" : run.output.replace(/\n$/, "")
                textFormat: Text.PlainText
                wrapMode: Text.WrapAnywhere
                color: run.output === "" ? Theme.muted : Theme.text
                font.family: Theme.mono
                font.pixelSize: 11
            }
        }
    }
}
