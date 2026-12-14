import Quickshell
import Quickshell.Services.Pipewire
import QtQuick

// Scroll to change volume, right click to mute, left click for the mixer.
Pill {
    id: vol
    readonly property PwNode sink: Pipewire.defaultAudioSink
    readonly property real level: sink?.audio?.volume ?? 0
    readonly property bool muted: sink?.audio?.muted ?? false

    PwObjectTracker { objects: [vol.sink] }

    onClicked: m => {
        if (m.button === Qt.RightButton && sink?.audio) sink.audio.muted = !muted;
        else Quickshell.execDetached(["pavucontrol"]);
    }
    onWheel: w => {
        if (!sink?.audio) return;
        const step = w.angleDelta.y > 0 ? 0.05 : -0.05;
        sink.audio.volume = Math.max(0, Math.min(1, level + step));
    }

    Icon {
        text: vol.muted ? "" : (vol.level < 0.01 ? "" : (vol.level < 0.5 ? "" : ""))
        color: vol.muted ? Theme.alert : Theme.text
        width: 16
    }
    Text {
        text: vol.muted ? "muted" : Math.round(vol.level * 100) + "%"
        color: vol.muted ? Theme.alert : Theme.text
        font.family: Theme.mono
        font.pixelSize: 12
    }
}
