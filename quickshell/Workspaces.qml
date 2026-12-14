import Quickshell
import Quickshell.Hyprland
import QtQuick

// Workspace numbers with a highlight that slides to the focused one.
// 1-3 always show; others appear while they exist.
Item {
    id: root

    readonly property int active: Hyprland.focusedWorkspace?.id ?? 1
    readonly property var ids: {
        const s = new Set([1, 2, 3]);
        for (const w of Hyprland.workspaces.values)
            if (w.id > 0) s.add(w.id);
        return Array.from(s).sort((a, b) => a - b);
    }

    implicitWidth: row.implicitWidth
    implicitHeight: Theme.pillHeight

    Rectangle {
        id: highlight
        readonly property Item target: {
            root.active; rep.count;
            for (let i = 0; i < rep.count; i++) {
                const it = rep.itemAt(i);
                if (it && it.wsId === root.active) return it;
            }
            return null;
        }
        visible: target !== null
        x: target ? target.x : 0
        width: target ? target.width : 0
        height: Theme.pillHeight - 4
        anchors.verticalCenter: parent.verticalCenter
        radius: height / 2
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0; color: Theme.accent }
            GradientStop { position: 1; color: Theme.accentDeep }
        }
        Behavior on x { SpringAnimation { spring: 4; damping: 0.4; epsilon: 0.3 } }
        Behavior on width { SpringAnimation { spring: 4; damping: 0.4; epsilon: 0.3 } }
    }

    Row {
        id: row
        anchors.verticalCenter: parent.verticalCenter
        spacing: 2

        Repeater {
            id: rep
            model: root.ids

            Item {
                required property int modelData
                readonly property int wsId: modelData
                readonly property var ws: Hyprland.workspaces.values.find(w => w.id === wsId) ?? null
                readonly property bool occupied: (ws?.toplevels?.values?.length ?? 0) > 0
                readonly property bool isActive: wsId === root.active

                width: isActive ? 38 : 26
                height: Theme.pillHeight - 4
                Behavior on width { SpringAnimation { spring: 4; damping: 0.4; epsilon: 0.3 } }

                Text {
                    anchors.centerIn: parent
                    text: parent.wsId
                    font.family: Theme.mono
                    font.pixelSize: 12
                    font.bold: parent.isActive
                    color: parent.isActive ? Theme.bg : (parent.occupied ? Theme.text : Theme.dim)
                    Behavior on color { ColorAnimation { duration: 150 } }
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Hyprland.dispatch(`hl.dsp.focus({ workspace = ${parent.wsId} })`)
                }
            }
        }
    }

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.NoButton
        onWheel: w => Hyprland.dispatch(`hl.dsp.focus({ workspace = "${w.angleDelta.y > 0 ? "e-1" : "e+1"}" })`)
    }
}
