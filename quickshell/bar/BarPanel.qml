import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import QtQuick
import qs
import qs.components

// A bar pill that grows into a panel, the way the island does. It's a window of its
// own above the bar (like the island's), its top right corner on the pill's. The
// shape starts as the pill, with the pill's face drawn in its top right corner, and
// springs down and to the left into the panel; the content shows as a Card once the
// shape is most of the way there, and the face fades as the content comes in.
// Clicking outside (anywhere but the bar) or Escape asks to close it through
// dismissed(); the face's corner still acts as the pill, so content leaves it free.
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
    readonly property real panelH: Math.max(pill.height, body.implicitHeight)
    // Room for the grow spring to carry the shape past its size before it settles
    readonly property int spare: 24

    screen: barWindow.screen
    anchors.top: true
    anchors.right: true
    margins.right: Math.round(barWindow.width - pillAt.x - pill.width)
    implicitWidth: panelW + spare
    implicitHeight: pillAt.y + roomH + spare
    // The tallest it has been since it opened: a panel getting shorter springs there, and
    // a window that shrank at once would cut its bottom off
    property real roomH: 0
    function fit() { roomH = visible ? Math.max(roomH, panelH) : panelH; }
    onPanelHChanged: fit()
    Component.onCompleted: fit()
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    visible: open || (used && (curW > pill.width + 0.5 || curH > pill.height + 0.5))
    // Opened, and not all the way closed yet. A pill getting narrower leaves curW behind
    // for a moment too, and that shows nothing
    property bool used: false
    onOpenChanged: if (open) used = true
    onVisibleChanged: {
        if (!visible) used = false;
        fit();
    }
    WlrLayershell.namespace: "shell-bar-panel"
    // Keyboard for Escape; the focus grab moves it here
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

    readonly property real wantW: open ? panelW : pill.width
    readonly property real wantH: open ? panelH : pill.height
    // The shape rounds these so its edges sit on whole pixels
    readonly property real curW: sizeW.at
    readonly property real curH: sizeH.at
    GrowingSize { id: sizeW; to: pop.wantW }
    GrowingSize { id: sizeH; to: pop.wantH }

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
            open: open, visible: visible, progress: card.progress, face: 1 - card.progress,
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

        Card {
            id: card
            anchors.right: parent.right
            width: pop.panelW
            height: pop.panelH
            active: pop.open
            body: pop.panelH
            openBody: pop.curH

            Column {
                id: body
                anchors.right: parent.right
                padding: 14
                spacing: 10
                focus: true
                Keys.onEscapePressed: pop.dismissed()
            }
        }

        Item {
            anchors.right: parent.right
            width: pop.pill.width
            height: pop.pill.height

            Loader {
                anchors.centerIn: parent
                sourceComponent: pop.face
                opacity: 1 - card.progress
                visible: opacity > 0
            }
            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                onClicked: m => pop.pill.clicked(m)
                onWheel: w => pop.pill.wheel(w)
            }
        }
    }
}
