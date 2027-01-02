pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick

// What voxtype (Ctrl+Space dictation) is doing, and how loud the microphone is while
// it records. The daemon writes its state to files; its audio bridge prints levels.
Singleton {
    id: root

    // A test has a folder of its own, so real dictation never shows up in it
    readonly property string testDir: Quickshell.env("ISLAND_TEST_DIR") ?? ""
    readonly property string dir: (testDir !== "" ? testDir : Quickshell.env("XDG_RUNTIME_DIR")) + "/voxtype"

    property string phase: "idle"
    readonly property bool recording: phase === "recording" || phase === "streaming"
    readonly property bool writing: phase === "transcribing"
    readonly property bool busy: recording || writing

    // Newest last, 0-1
    readonly property int bars: 32
    readonly property var silence: Array(bars).fill(0)
    property var levels: silence

    onRecordingChanged: {
        if (!recording) return;
        levels = silence;
        meter.peak = 0;
    }

    // A watch on a missing folder never starts, and at login the shell is up before
    // voxtype has made its own
    Process {
        running: true
        command: ["mkdir", "-p", root.dir]
        onExited: state.path = root.dir + "/state"
    }

    FileView {
        id: state
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoadFailed: root.phase = "idle"
        // Rewritten in place, so a read can find it empty for a moment
        onLoaded: {
            const now = text().trim();
            if (now !== "") root.phase = now;
        }
    }

    Process {
        running: root.recording
        command: [root.testDir !== "" ? root.testDir + "/audio-bridge" : "voxtype-audio-bridge"]
        stdout: SplitParser {
            onRead: line => {
                let frame;
                try { frame = JSON.parse(line); } catch (e) { return; }
                if (frame.peak > meter.peak) meter.peak = frame.peak;
            }
        }
    }

    // One bar per tick, however often the bridge reports: the loudest since the last
    Timer {
        id: meter
        property real peak: 0
        // Speech peaks sit between about -45 and -6 dB
        function height(peak) {
            return peak <= 0 ? 0 : Math.max(0, Math.min(1, (20 * Math.log10(peak) + 45) / 39));
        }
        running: root.recording
        interval: 60
        repeat: true
        onTriggered: {
            root.levels = root.levels.slice(1).concat(height(peak));
            peak = 0;
        }
    }
}
