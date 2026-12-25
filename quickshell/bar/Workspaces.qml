import Quickshell
import Quickshell.Hyprland
import Quickshell.Widgets
import QtQuick
import qs
import qs.services

// Workspace numbers with a highlight that slides to the focused one.
// 1-3 always show; others appear while they exist. While a maximized window hides
// others, the focused number opens up to show an icon for each window there.
Item {
    id: root

    readonly property int active: Hyprland.focusedWorkspace?.id ?? 1
    readonly property var ids: {
        const s = new Set([1, 2, 3]);
        for (const w of Hyprland.workspaces.values)
            if (w.id > 0) s.add(w.id);
        return Array.from(s).sort((a, b) => a - b);
    }

    // Where a hovered window's title has to end
    property real maxWidth: 520
    property var hovered: null

    function state() {
        const item = highlight.target;
        const box = i => {
            const at = i.mapToItem(null, 0, 0);
            return { x: at.x, y: at.y, w: i.width, h: i.height };
        };
        return {
            shown: Windows.covered,
            highlight: { on: root.active, x: highlight.x, goal: highlight.goal },
            settled: item !== null && Math.abs(item.width - item.wantW) < 0.5,
            title: title.opacity > 0 ? title.text : "",
            icons: item ? item.icons().map(i => ({ address: i.modelData.address, active: i.current, box: box(i) })) : []
        };
    }

    implicitWidth: row.implicitWidth
    implicitHeight: Theme.pillHeight

    // Holds the number and its icons together, behind the highlight
    Rectangle {
        x: highlight.target?.x ?? 0
        width: highlight.target?.width ?? 0
        height: Theme.pillHeight - 4
        anchors.verticalCenter: parent.verticalCenter
        radius: height / 2
        color: Theme.surface
        opacity: Windows.covered ? 1 : 0
        Behavior on opacity { Fade {} }
    }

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
        // Where the number will end up, not where it is: following it as the others resize
        // would restart the spring every frame, and it wouldn't move until they're done
        readonly property real goal: target ? row.restingBefore(target.index) : 0
        x: goal
        width: target ? target.numberW : 0
        height: Theme.pillHeight - 4
        anchors.verticalCenter: parent.verticalCenter
        radius: height / 2
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0; color: Theme.accent }
            GradientStop { position: 1; color: Theme.accentDeep }
        }
        Behavior on x { Spring { preset: Motion.slide } }
        Behavior on width { Spring { preset: Motion.slide } }
    }

    // Placed by hand: a Row only moves its items once the window draws a frame, which the
    // test compositor's rarely does, so clicks there would miss
    Item {
        id: row
        anchors.verticalCenter: parent.verticalCenter
        height: Theme.pillHeight - 4
        implicitWidth: before(rep.count) - 2
        width: implicitWidth

        // Where the nth number starts
        function before(n) {
            let x = 0;
            for (let i = 0; i < n && i < rep.count; i++) x += (rep.itemAt(i)?.width ?? 0) + 2;
            return x;
        }
        // The same once every number has its final width
        function restingBefore(n) {
            let x = 0;
            for (let i = 0; i < n && i < rep.count; i++) x += (rep.itemAt(i)?.wantW ?? 0) + 2;
            return x;
        }

        Repeater {
            id: rep
            // Keeps the numbers that stay when one comes or goes; a plain array rebuilds them all
            model: ScriptModel { values: root.ids }

            Item {
                id: space
                required property int modelData
                required property int index
                readonly property int wsId: modelData
                readonly property var ws: Hyprland.workspaces.values.find(w => w.id === wsId) ?? null
                readonly property bool occupied: (ws?.toplevels?.values?.length ?? 0) > 0
                readonly property bool isActive: wsId === root.active

                readonly property bool open: isActive && Windows.covered
                readonly property real numberW: isActive ? 38 : 26
                readonly property real wantW: numberW + (open ? strip.width + 8 : 0)

                function icons() {
                    const all = [];
                    for (let i = 0; i < wins.count; i++) if (wins.itemAt(i)) all.push(wins.itemAt(i));
                    return all;
                }

                x: row.before(index)
                width: wantW
                height: Theme.pillHeight - 4
                Behavior on width { Spring { preset: Motion.slide } }

                Text {
                    width: space.numberW
                    height: parent.height
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                    text: parent.wsId
                    font.family: Theme.mono
                    font.pixelSize: 12
                    font.bold: parent.isActive
                    color: parent.isActive ? Theme.bg : (parent.occupied ? Theme.text : Theme.muted)
                    Behavior on color { Feedback {} }
                }

                MouseArea {
                    anchors.fill: parent
                    // To the screen's edge above, and as far below
                    anchors.topMargin: -(Theme.barHeight - space.height) / 2
                    anchors.bottomMargin: anchors.topMargin
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Hyprland.dispatch(`hl.dsp.focus({ workspace = ${parent.wsId} })`)
                }

                Item {
                    x: space.numberW
                    width: Math.max(0, space.width - x)
                    height: parent.height
                    clip: true
                    enabled: space.open
                    opacity: space.open ? 1 : 0
                    visible: opacity > 0
                    Behavior on opacity { Fade {} }

                    Item {
                        id: strip
                        x: 4
                        width: wins.count * 26
                        height: parent.height

                        Repeater {
                            id: wins
                            model: space.isActive ? space.ws?.toplevels ?? null : null

                            Item {
                                id: win
                                required property var modelData
                                required property int index
                                readonly property bool current: modelData === Hyprland.activeToplevel
                                x: index * width
                                width: 26
                                height: strip.height
                                Component.onDestruction: if (root.hovered === modelData) root.hovered = null

                                Rectangle {
                                    anchors.fill: parent
                                    anchors.margins: 1
                                    radius: 7
                                    color: win.current ? Theme.dim : iconMouse.containsMouse ? Theme.surfaceHi : Theme.surface
                                    Behavior on color { Feedback {} }
                                }
                                IconImage {
                                    anchors.centerIn: parent
                                    implicitSize: 16
                                    source: Windows.icon(win.modelData)
                                    asynchronous: true
                                }
                                MouseArea {
                                    id: iconMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onContainsMouseChanged: {
                                        if (containsMouse) root.hovered = win.modelData;
                                        else if (root.hovered === win.modelData) root.hovered = null;
                                    }
                                    onClicked: Windows.pick(win.modelData)
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    Text {
        id: title
        readonly property string wanted: Windows.covered ? root.hovered?.title ?? "" : ""
        // Keeps the last title while it fades out
        onWantedChanged: if (wanted) text = wanted
        anchors {
            left: row.right
            leftMargin: 12
            verticalCenter: parent.verticalCenter
        }
        width: Math.max(0, Math.min(implicitWidth, root.maxWidth - row.width - 12))
        elide: Text.ElideRight
        textFormat: Text.PlainText
        font.family: Theme.sans
        font.pixelSize: 12
        color: Theme.muted
        opacity: wanted ? 1 : 0
        Behavior on opacity { Fade {} }
    }

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.NoButton
        onWheel: w => Hyprland.dispatch(`hl.dsp.focus({ workspace = "${w.angleDelta.y > 0 ? "e-1" : "e+1"}" })`)
    }
}
