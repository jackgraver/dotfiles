pragma Singleton

import Quickshell
import Quickshell.Hyprland
import QtQuick

// The windows on the focused workspace, and moving between them while one is maximized.
// Hyprland keeps the next one maximized (misc.on_focus_under_fullscreen in hyprland.lua).
Singleton {
    id: root

    readonly property var workspace: Hyprland.focusedWorkspace
    readonly property var list: workspace?.toplevels?.values ?? []
    // A maximized window is hiding others
    readonly property bool covered: (workspace?.hasFullscreen ?? false) && list.length > 1

    function focus(win) {
        Hyprland.dispatch(`hl.dsp.focus({ window = "address:0x${win.address}" })`);
    }
    // The same from a click: Hyprland puts the pointer on the window it goes to, so put
    // it back where the click was
    function pick(win) {
        Hyprland.dispatch(`function()
            local at = hl.get_cursor_pos()
            hl.dispatch(hl.dsp.focus({ window = "address:0x${win.address}" }))
            if at then hl.dispatch(hl.dsp.cursor.move({ x = at.x, y = at.y })) end
        end`);
    }
    function cycle(step) {
        if (!covered) return;
        const at = list.indexOf(Hyprland.activeToplevel);
        focus(list[at < 0 ? 0 : (at + step + list.length) % list.length]);
    }
    function icon(win): string {
        // The entries load after startup; reading them makes a binding look again
        DesktopEntries.applications.values.length;
        const entry = DesktopEntries.heuristicLookup(win?.wayland?.appId ?? "");
        return Quickshell.iconPath(entry?.icon ?? "", "application-x-executable");
    }
}
