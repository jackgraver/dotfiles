import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import QtQuick
import qs
import qs.components

// A bar pill that grows into a panel, the way the island does. It's a window of its
// own above the bar (like the island's), its top right corner on the pill's. The
// shape starts as the pill, with the pill's face drawn in its top row, and springs
// down and to the left into the panel; the content shows as a Card once the shape is
// most of the way there. Clicking outside (anywhere but the bar) or Escape asks to
// close it through dismissed(); the top row acts as the pill.
PanelWindow {
    id: pop
    required property Item pill
    required property var barWindow
    property bool open: false
    // What the pill shows, drawn again in the panel's top row
    property Component face
    default property alias content: body.data
    signal dismissed

    // Where the pill is in the bar; the reads make it follow the pill as the bar's
    // right side changes width
    readonly property point pillAt: {
        pill.x; pill.width; pill.parent.x; pill.parent.width; barWindow.width;
        return pill.mapToItem(null, 0, 0);
    }
    readonly property real panelW: Math.max(body.implicitWidth, pill.width)
    readonly property real panelH: pill.height + body.implicitHeight
    // Room for the grow spring to carry the shape past its size before it settles
    readonly property int spare: 24

    screen: barWindow.screen
    anchors.top: true
    anchors.right: true
    margins.right: Math.round(barWindow.width - pillAt.x - pill.width)
    implicitWidth: panelW + spare
    implicitHeight: pillAt.y + panelH + spare
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    visible: open || curW > pill.width + 0.5 || curH > pill.height + 0.5
    WlrLayershell.namespace: "shell-bar-panel"
    // Keyboard for Escape; the focus grab moves it here
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

    readonly property real wantW: open ? panelW : pill.width
    readonly property real wantH: open ? panelH : pill.height
    // The springs run on these; the shape rounds them so its edges sit on whole pixels
    property real curW: wantW
    property real curH: wantH
    property bool growingW: false
    property bool growingH: false
    onWantWChanged: growingW = wantW > curW
    onWantHChanged: growingH = wantH > curH
    Behavior on curW { Spring { preset: pop.growingW ? Motion.grow : Motion.shrink } }
    Behavior on curH { Spring { preset: pop.growingH ? Motion.grow : Motion.shrink } }

    // Input only on the finished panel, not the moving shape: the compositor doesn't
    // redo the region every frame
    mask: Region { item: maskBox }
    Item {
        id: maskBox
        x: pop.width - width
        y: pop.pillAt.y
        width: pop.open ? pop.panelW : 0
        height: pop.open ? pop.panelH : 0
    }

    HyprlandFocusGrab {
        windows: [pop, pop.barWindow]
        active: pop.open && pop.visible
        onCleared: pop.dismissed()
    }

    // For tests: where things are, in the bar window's coordinates (both windows
    // start at the screen's top edge)
    function boxOf(item) {
        const q = item.mapToItem(null, 0, 0);
        return { x: Math.round(pillAt.x + pill.width - width + q.x), y: Math.round(q.y), w: item.width, h: item.height };
    }
    function state() {
        return {
            open: open, visible: visible, progress: card.progress,
            pill: { x: Math.round(pillAt.x), y: Math.round(pillAt.y), w: pill.width, h: pill.height },
            shape: boxOf(shape), mask: boxOf(maskBox)
        };
    }

    Rectangle {
        id: shape
        x: pop.width - width
        y: pop.pillAt.y
        width: Math.round(pop.curW)
        height: Math.round(pop.curH)
        radius: Math.min(height / 2, 16)
        color: Theme.surface
        clip: true

        Item {
            anchors.right: parent.right
            width: pop.pill.width
            height: pop.pill.height

            Loader {
                anchors.centerIn: parent
                sourceComponent: pop.face
            }
            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                onClicked: m => pop.pill.clicked(m)
                onWheel: w => pop.pill.wheel(w)
            }
        }

        Card {
            id: card
            anchors.right: parent.right
            y: pop.pill.height
            width: pop.panelW
            height: body.implicitHeight
            active: pop.open
            body: body.implicitHeight
            openBody: pop.curH - pop.pill.height

            Column {
                id: body
                anchors.right: parent.right
                padding: 14
                topPadding: 8
                spacing: 10
                focus: true
                Keys.onEscapePressed: pop.dismissed()
            }
        }
    }
}
