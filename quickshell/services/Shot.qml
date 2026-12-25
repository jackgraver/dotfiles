pragma Singleton

import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import QtQuick

// Screenshots. ShotPicker freezes the screen and hands over the picked part; it goes
// on the clipboard at once, and the island offers to edit it (satty) or keep it as a file.
Singleton {
    id: root

    readonly property string testDir: Quickshell.env("ISLAND_TEST_DIR") ?? ""
    // Shots not saved live here, in memory, for an hour at most
    readonly property string scratch: (testDir !== "" ? testDir : Quickshell.env("XDG_RUNTIME_DIR")) + "/shell-shots"
    readonly property string folder: (testDir !== "" ? testDir : Quickshell.env("HOME") + "/Pictures") + "/Screenshots"

    property bool picking: false
    // The shot the island is offering: { path, w, h }
    property var last: null
    property bool saved: false
    property string error: ""

    signal taken()

    function pick() {
        if (picking) {
            picking = false;
            return;
        }
        prepare.running = true;
        Hyprland.refreshToplevels();
        picking = true;
    }
    function newPath(): string {
        return `${scratch}/${Date.now()}.png`;
    }
    // The picker wrote the shot to `path`
    function finish(path, w, h, andEdit) {
        expiry.restart();
        last = { path: path, w: w, h: h };
        saved = false;
        error = "";
        Quickshell.execDetached(["sh", "-c", 'wl-copy --type image/png < "$1"', "copy", path]);
        if (andEdit) edit();
        else taken();
    }
    Timer {
        id: expiry
        interval: 61 * 60 * 1000
        onTriggered: prepare.running = true
    }
    function edit() {
        // On its own, so the next shot or a reload of the shell doesn't close it
        if (last) editor.exec(["sh", "-c",
            'command -v satty >/dev/null || exit 1; setsid -f satty --filename "$1" >/dev/null 2>&1', "edit", last.path]);
    }
    function save() {
        if (last && !saved) saver.exec(["sh", "-c",
            'mkdir -p "$2" && cp "$1" "$2/Screenshot from $(date "+%Y-%m-%d %H-%M-%S").png"', "save", last.path, folder]);
    }

    Process {
        id: prepare
        running: true
        command: ["sh", "-c", 'mkdir -p -m 700 "$1" && find "$1" -name "*.png" -mmin +60 -delete', "prepare", root.scratch]
    }
    Process {
        id: editor
        onExited: code => { if (code !== 0) root.fail("Install satty to edit"); }
    }
    Process {
        id: saver
        onExited: code => {
            if (code === 0) root.saved = true;
            else root.fail("Couldn't save it");
        }
    }
    function fail(what) {
        error = what;
        taken();
    }
}
