import Quickshell
import Quickshell.Services.Pipewire
import QtQuick
import qs
import qs.components

// Output and input volume and device, and a level per app that's playing.
Column {
    id: audio
    property bool live: false
    signal mixer

    readonly property var nodes: Pipewire.nodes.values
    readonly property var allSinks: nodes.filter(n => n.type === PwNodeType.AudioSink)
    readonly property var allSources: nodes.filter(n => n.type === PwNodeType.AudioSource)
    // Devices with nothing behind them (an unplugged jack) report no volume
    readonly property var sinks: allSinks.filter(n => !isNaN(n.audio?.volume))
    readonly property var sources: allSources.filter(n => !isNaN(n.audio?.volume))
    readonly property var apps: nodes.filter(n => n.type === PwNodeType.AudioOutStream)

    PwObjectTracker {
        objects: audio.live ? audio.allSinks.concat(audio.allSources, audio.apps) : []
    }

    onLiveChanged: if (!live) outputs.expanded = inputs.expanded = false

    width: 300
    spacing: 8

    SectionLabel { text: "Output" }
    VolumeRow {
        width: parent.width
        node: Pipewire.defaultAudioSink
    }
    DeviceList {
        id: outputs
        width: parent.width
        nodes: audio.sinks
        current: Pipewire.defaultAudioSink
        onPicked: node => Pipewire.preferredDefaultAudioSink = node
    }

    Item { width: 1; height: 4 }
    SectionLabel { text: "Input" }
    VolumeRow {
        width: parent.width
        node: Pipewire.defaultAudioSource
        glyph: ""
        mutedGlyph: ""
    }
    DeviceList {
        id: inputs
        width: parent.width
        nodes: audio.sources
        current: Pipewire.defaultAudioSource
        onPicked: node => Pipewire.preferredDefaultAudioSource = node
    }

    Item { width: 1; height: 4; visible: audio.apps.length > 0 }
    SectionLabel { text: "Apps"; visible: audio.apps.length > 0 }
    Repeater {
        model: ScriptModel { values: audio.live ? audio.apps : [] }

        Column {
            id: app
            required property PwNode modelData
            readonly property var props: modelData.properties ?? {}
            width: audio.width
            spacing: 2

            Text {
                width: parent.width
                text: {
                    const name = app.props["application.name"] || app.modelData.description || app.modelData.name;
                    const media = app.props["media.name"];
                    return media && media !== name ? name + "  ·  " + media : name;
                }
                textFormat: Text.PlainText
                maximumLineCount: 1
                elide: Text.ElideRight
                color: Theme.text
                font.family: Theme.sans
                font.pixelSize: 12
            }
            VolumeRow {
                width: parent.width
                node: app.modelData
            }
        }
    }

    Item { width: 1; height: 2 }
    Text {
        anchors.right: parent.right
        text: "Open mixer"
        color: mixerArea.containsMouse ? Theme.accent : Theme.muted
        Behavior on color { Feedback {} }
        font.family: Theme.sans
        font.pixelSize: 11
        font.bold: true
        MouseArea {
            id: mixerArea
            anchors.fill: parent
            anchors.margins: -4
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: audio.mixer()
        }
    }
}
