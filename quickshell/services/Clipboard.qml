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
    // Briefly undefined while a reload restores it
    readonly property var items: saved.items ?? []

    function copy(text) {
        Quickshell.execDetached(["wl-copy", "--", text]);
    }
    // Copy it, then paste into the window that gets the keyboard back once the island
    // closes. Terminals paste with Ctrl+Shift+V (Ctrl+V is a key they pass on).
    readonly property var terminals: ["kitty", "herdr-app", "island-run", "foot", "footclient", "Alacritty",
        "org.wezfurlong.wezterm", "com.mitchellh.ghostty", "org.gnome.Ptyxis", "org.gnome.Console"]
    function paste(text) {
        copy(text);
        Quickshell.execDetached(["sh", "-c",
            'sleep 0.2; class=$(hyprctl activewindow -j | jq -r .class); ' +
            'if printf "%s\\n" "$@" | grep -qxF -- "$class"; then wtype -M ctrl -M shift -k v -m shift -m ctrl; ' +
            'else wtype -M ctrl -k v -m ctrl; fi', "paste"].concat(terminals));
    }
    function forget(text) {
        saved.items = saved.items.filter(t => t !== text);
    }
    function add(text) {
        if (text.trim() === "") return;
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
