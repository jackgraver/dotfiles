import Quickshell
import Quickshell.Services.Pipewire
import QtQuick
import qs
import qs.components

// Click for the audio panel, scroll to change volume, right click to mute,
// middle click for the full mixer.
Pill {
    id: vol
    required property var barWindow
    readonly property PwNode sink: Pipewire.defaultAudioSink
    readonly property real level: sink?.audio?.volume || 0
    readonly property bool muted: sink?.audio?.muted ?? false

    PwObjectTracker { objects: [vol.sink] }

    active: barWindow.popup === "audio"
    onClicked: m => {
        if (m.button === Qt.RightButton) {
            if (sink?.audio) sink.audio.muted = !muted;
        } else if (m.button === Qt.MiddleButton) {
            Quickshell.execDetached(["pavucontrol"]);
        } else {
            barWindow.toggle("audio");
        }
    }
    onWheel: w => {
        if (!sink?.audio) return;
        const step = w.angleDelta.y > 0 ? 0.05 : -0.05;
        sink.audio.volume = Math.max(0, Math.min(1, level + step));
    }

    VolumeFace {
        level: vol.level
        muted: vol.muted
    }

    readonly property alias popup: panel
    function state() {
        return Object.assign(panel.state(), { outputs: audio.sinks.length });
    }
    BarPanel {
        id: panel
        pill: vol
        face: Component {
            VolumeFace {
                level: vol.level
                muted: vol.muted
            }
        }
        barWindow: vol.barWindow
        open: vol.active
        onDismissed: vol.barWindow.close("audio")

        AudioPanel {
            id: audio
            live: vol.active
            onMixer: {
                vol.barWindow.close("audio");
                Quickshell.execDetached(["pavucontrol"]);
            }
        }
    }
}
