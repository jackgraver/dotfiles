pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick

// While a test drives the shell, anything it would save (command history, launch
// counts, …) stays in memory only and is dropped when the test ends: `on` goes false
// and each store reloads from disk. Every store that writes to disk checks `on`.
// `qs ipc call test start` / `stop`. Ends by itself if a killed test never stops it.
// Kept across shell reloads: a test that reloads the shell is still a test. Stores act
// on `started` and `ended`, not on `on` changing: `on` also changes when a reload
// restores it, which is neither.
Singleton {
    id: mode

    readonly property alias on: kept.on
    signal started()
    signal ended()

    function end() {
        limit.stop();
        if (!kept.on) return;
        kept.on = false;
        ended();
    }

    PersistentProperties {
        id: kept
        reloadableId: "testMode"
        property bool on: false
        property real ends: 0
        onLoaded: {
            if (!on) return;
            const left = ends - Date.now();
            if (left <= 0) {
                mode.end();
            } else {
                limit.interval = left;
                limit.restart();
            }
        }
    }

    readonly property int maxRun: 120000
    Timer {
        id: limit
        onTriggered: mode.end()
    }

    IpcHandler {
        target: "test"
        function start(): void {
            kept.ends = Date.now() + mode.maxRun;
            limit.interval = mode.maxRun;
            limit.restart();
            if (kept.on) return;
            kept.on = true;
            mode.started();
        }
        function stop(): void { mode.end(); }
        function isOn(): bool { return mode.on; }
        // Where a store keeps its file, for checking a test left it alone
        function statePath(name: string): string { return Quickshell.statePath(name); }
        // As saving a file would: notifications and other kept state survive it
        function reload(): void { Quickshell.reload(false); }
    }
}
