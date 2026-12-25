// Picks what to take a screenshot of, on a frozen picture of the screen: drag an area,
// click a window, or Enter for the whole screen. Shift goes straight to the editor,
// Esc or a right click leaves.

import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import QtQuick
import qs.services

PanelWindow {
    id: win

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "shell-shot"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    color: "transparent"

    // ---- what is picked ----------------------------------------------------
    readonly property var monitor: Hyprland.monitorFor(screen)
    // Topmost first
    readonly property var windows: {
        const special = monitor?.lastIpcObject?.specialWorkspace?.id ?? 0;
        const shown = special !== 0 ? special : monitor?.activeWorkspace?.id;
        return Hyprland.toplevels.values.map(t => t.lastIpcObject)
            .filter(w => w?.at && w.mapped && !w.hidden && w.workspace.id === shown)
            .sort((a, b) => b.fullscreen - a.fullscreen || b.floating - a.floating || a.focusHistoryID - b.focusHistoryID)
            .map(w => clamp(w.at[0] - screen.x, w.at[1] - screen.y, w.size[0], w.size[1]));
    }
    function clamp(x, y, w, h) {
        const left = Math.max(0, x), top = Math.max(0, y);
        return Qt.rect(left, top, Math.min(win.width, x + w) - left, Math.min(win.height, y + h) - top);
    }
    readonly property rect whole: Qt.rect(0, 0, width, height)
    readonly property rect hoveredWindow: windows.find(r =>
        area.mouseX >= r.x && area.mouseX < r.x + r.width && area.mouseY >= r.y && area.mouseY < r.y + r.height) ?? whole
    readonly property rect dragged: Qt.rect(
        Math.min(area.fromX, area.toX), Math.min(area.fromY, area.toY),
        Math.abs(area.toX - area.fromX), Math.abs(area.toY - area.fromY))
    readonly property rect picked: area.dragging ? dragged : area.containsMouse ? hoveredWindow : whole

    property bool done: false
    // Picked before the screen's picture arrived (it takes a tenth of a second)
    property var early: null
    function take(r, edit) {
        if (done || r.width < 1 || r.height < 1) return;
        if (!frozen.hasContent) {
            early = () => take(r, edit);
            return;
        }
        done = true;
        crop.sourceRect = r;
        const size = Qt.size(Math.round(r.width * win.devicePixelRatio), Math.round(r.height * win.devicePixelRatio));
        const path = Shot.newPath();
        crop.grabToImage(shot => {
            const written = shot.saveToFile(path);
            Shot.picking = false;
            if (written) Shot.finish(path, size.width, size.height, edit);
            else Shot.fail("Couldn't take it");
        }, size);
    }

    // ---- the picture -------------------------------------------------------
    // Under the frozen screen, so it is never seen; the shot is rendered from it
    ShaderEffectSource {
        id: crop
        width: sourceRect.width
        height: sourceRect.height
        sourceItem: frozen
        smooth: false
    }
    ScreencopyView {
        id: frozen
        anchors.fill: parent
        captureSource: win.screen
        onHasContentChanged: if (hasContent && win.early) win.early()
    }

    Item {
        id: ui
        anchors.fill: parent
        focus: true
        opacity: frozen.hasContent ? 1 : 0
        Behavior on opacity { Fade {} }

        Keys.onEscapePressed: Shot.picking = false
        Keys.onReturnPressed: e => win.take(win.whole, e.modifiers & Qt.ShiftModifier)
        Keys.onEnterPressed: e => win.take(win.whole, e.modifiers & Qt.ShiftModifier)

        // Everything but the picked part, dimmed
        component Shade: Rectangle {
            color: Theme.bg
            opacity: 0.55
        }
        Shade { width: parent.width; height: win.picked.y }
        Shade { y: win.picked.y + win.picked.height; width: parent.width; height: parent.height - y }
        Shade { y: win.picked.y; width: win.picked.x; height: win.picked.height }
        Shade { x: win.picked.x + win.picked.width; y: win.picked.y; width: parent.width - x; height: win.picked.height }

        Rectangle {
            x: win.picked.x - 1
            y: win.picked.y - 1
            width: win.picked.width + 2
            height: win.picked.height + 2
            color: "transparent"
            border.width: 1
            border.color: Theme.accent
        }

        // Its size, inside the corner when there is no room below
        Rectangle {
            visible: area.dragging
            x: Math.max(6, Math.min(parent.width - width - 6, win.picked.x + win.picked.width - width))
            y: win.picked.y + win.picked.height + 8 + height > parent.height
                ? win.picked.y + win.picked.height - height - 8 : win.picked.y + win.picked.height + 8
            width: sizeText.implicitWidth + 16
            height: 24
            radius: 12
            color: Theme.surface
            Text {
                id: sizeText
                anchors.centerIn: parent
                text: `${Math.round(win.dragged.width * win.devicePixelRatio)} × ${Math.round(win.dragged.height * win.devicePixelRatio)}`
                color: Theme.text
                font.family: Theme.mono
                font.pixelSize: 12
            }
        }

        // How it works, out of the way once a drag starts
        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            y: parent.height - height - 32
            width: hint.implicitWidth + 32
            height: 34
            radius: 17
            color: Theme.surface
            opacity: area.dragging ? 0 : 1
            Behavior on opacity { Fade {} }
            Text {
                id: hint
                anchors.centerIn: parent
                text: "Drag an area  ·  Click a window  ·  Enter for the whole screen  ·  Shift to edit"
                color: Theme.muted
                font.family: Theme.sans
                font.pixelSize: 12
            }
        }

        MouseArea {
            id: area
            property int fromX: 0
            property int fromY: 0
            property int toX: 0
            property int toY: 0
            property bool dragging: false

            anchors.fill: parent
            hoverEnabled: true
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            // Blank until the picture is in, or the pointer could end up in it
            cursorShape: frozen.hasContent ? Qt.CrossCursor : Qt.BlankCursor

            // Edges fall between pixels, so a drag to the last pixel includes it
            function follow(m) {
                toX = Math.max(0, Math.min(width, Math.round(m.x) + (m.x >= width - 1 ? 1 : 0)));
                toY = Math.max(0, Math.min(height, Math.round(m.y) + (m.y >= height - 1 ? 1 : 0)));
            }
            onPressed: m => {
                if (m.button === Qt.RightButton) {
                    Shot.picking = false;
                    return;
                }
                follow(m);
                fromX = toX;
                fromY = toY;
            }
            onPositionChanged: m => {
                if (!(pressedButtons & Qt.LeftButton)) return;
                follow(m);
                if (Math.abs(toX - fromX) > 4 || Math.abs(toY - fromY) > 4) dragging = true;
            }
            onReleased: m => {
                if (m.button === Qt.LeftButton) win.take(win.picked, m.modifiers & Qt.ShiftModifier);
            }
        }
    }
}
