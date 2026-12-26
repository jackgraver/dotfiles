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

    // Hyprland fades between maximized windows; go straight there instead, as between
    // workspaces. It reads the setting when it draws the next frame, not at the switch, so
    // animations stay off a moment; of several quick switches, the last turns them back on.
    readonly property int instantMs: 100
    function go(win, after: string) {
        Hyprland.dispatch(`function()
            local at = hl.get_cursor_pos()
            if instantSwitch or hl.get_config("animations.enabled") then
                hl.config({ animations = { enabled = false } })
                instantSwitch = (instantSwitch or 0) + 1
                local this = instantSwitch
                hl.timer(function()
                    if this ~= instantSwitch then return end
                    instantSwitch = nil
                    hl.config({ animations = { enabled = true } })
                end, { timeout = ${instantMs}, type = "oneshot" })
            end
            hl.dispatch(hl.dsp.focus({ window = "address:0x${win.address}" }))
            ${after}
        end`);
    }
    function focus(win) {
        go(win, "");
    }
    // The same from a click: Hyprland puts the pointer on the window it goes to, so put
    // it back where the click was
    function pick(win) {
        go(win, "if at then hl.dispatch(hl.dsp.cursor.move({ x = at.x, y = at.y })) end");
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
