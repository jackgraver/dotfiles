pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick

// Remembers what was copied (text only, newest first) so the island can offer it
// again. Kept in memory, never on disk: it survives shell reloads, not logging out.
// Skips copies a password manager marks as secret. A test's copies go when it ends.
Singleton {
    id: clip

    readonly property int keep: 50
    // Longer copies aren't remembered: filtering the list would stall the shell
    readonly property int longest: 500000
    // Briefly undefined while a reload restores it
    readonly property var items: saved.items ?? []

    function copy(text) {
        send(text, false);
    }
    // On stdin: a program's arguments can't hold more than 128 KB
    function send(text, thenPaste) {
        writer.text = text;
        writer.thenPaste = thenPaste;
        writer.stdinEnabled = true;
        writer.running = true;
    }
    Process {
        id: writer
        property string text
        property bool thenPaste
        command: ["wl-copy", "--type", "text/plain"]
        onStarted: {
            write(text);
            stdinEnabled = false;
        }
        onExited: code => { if (code === 0 && thenPaste) clip.pasteKeys(); }
    }
    // Copy it, then paste into the window that gets the keyboard back once the island
    // closes. Terminals paste with Ctrl+Shift+V (Ctrl+V is a key they pass on).
    readonly property var terminals: ["kitty", "herdr-app", "island-run", "foot", "footclient", "Alacritty",
        "org.wezfurlong.wezterm", "com.mitchellh.ghostty", "org.gnome.Ptyxis", "org.gnome.Console"]
    function paste(text) {
        send(text, true);
    }
    function pasteKeys() {
        Quickshell.execDetached(["sh", "-c",
            'sleep 0.2; class=$(hyprctl activewindow -j | jq -r .class); ' +
            'if printf "%s\\n" "$@" | grep -qxF -- "$class"; then wtype -M ctrl -M shift -k v -m shift -m ctrl; ' +
            'else wtype -M ctrl -k v -m ctrl; fi', "paste"].concat(terminals));
    }
    function forget(text) {
        // Still on the clipboard, it would be back in the list after a reload
        if (text === items[0])
            Quickshell.execDetached(["sh", "-c", "wl-paste --list-types | grep -q '^image/' || wl-copy --clear"]);
        saved.items = saved.items.filter(t => t !== text);
    }
    function add(text) {
        if (text.length > longest || text.trim() === "") return;
        saved.items = [text].concat(saved.items.filter(t => t !== text)).slice(0, keep);
    }

    // The history from before a test, put back when it ends. Kept with the history, so a
    // reload during the test doesn't lose it
    Connections {
        target: TestMode
        function onStarted() { saved.beforeTest = saved.items; }
        function onEnded() { saved.items = saved.beforeTest; }
    }

    PersistentProperties {
        id: saved
        reloadableId: "clipboard"
        // Typed lists: a `var` holding a JS array belongs to the old shell's JS engine
        // and comes back empty after a reload
        property list<string> items: []
        property list<string> beforeTest: []
    }

    // wl-paste runs the script for each new copy, with the copied text on stdin
    Process {
        running: true
        command: ["wl-paste", "--type", "text", "--watch", "sh", "-c",
            "wl-paste --list-types | grep -q x-kde-passwordManagerHint && { cat >/dev/null; exit; }; cat; printf '\\036'"]
        stdout: SplitParser {
            splitMarker: "\u001e"
            onRead: text => clip.add(text)
        }
    }
}
