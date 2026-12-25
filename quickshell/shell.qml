//@ pragma UseQApplication
// Entry point: per monitor, a bar strip and the island's own window above it.

import Quickshell
import Quickshell.Hyprland
import QtQuick
import qs.bar
import qs.island
import qs.services

ShellRoot {
    id: root

    // Keyboard tools in the island on the focused screen, bound in hypr/hyprland.lua
    function toggle(tool) {
        const here = screens.instances.find(s => s.modelData.name === Hyprland.focusedMonitor?.name);
        (here ?? screens.instances[0])?.island.toggle(tool);
    }
    GlobalShortcut {
        appid: "quickshell"
        name: "run"
        description: "Run a command from the island"
        onPressed: root.toggle("run")
    }
    GlobalShortcut {
        appid: "quickshell"
        name: "apps"
        description: "Find and open an app from the island"
        onPressed: root.toggle("apps")
    }
    GlobalShortcut {
        appid: "quickshell"
        name: "clip"
        description: "Paste something copied before"
        onPressed: root.toggle("clip")
    }
    GlobalShortcut {
        appid: "quickshell"
        name: "shot"
        description: "Take a screenshot"
        onPressed: Shot.pick()
    }
    GlobalShortcut {
        appid: "quickshell"
        name: "window-next"
        description: "Show the next window behind a maximized one"
        onPressed: Windows.cycle(1)
    }
    GlobalShortcut {
        appid: "quickshell"
        name: "window-prev"
        description: "Show the previous window behind a maximized one"
        onPressed: Windows.cycle(-1)
    }

    Variants {
        model: Shot.picking ? Quickshell.screens : []
        ShotPicker {
            required property var modelData
            screen: modelData
        }
    }

    Variants {
        id: screens
        model: Quickshell.screens

        Scope {
            id: perScreen
            property var modelData
            readonly property alias island: islandWin.island

            Wallpaper {
                screen: perScreen.modelData
            }
            Bar {
                id: bar
                screen: perScreen.modelData
                island: islandWin.island
            }
            // Created after the bar so it stacks above it on the same layer
            IslandWindow {
                id: islandWin
                screen: perScreen.modelData
                grabWindows: [islandWin, bar]
            }
        }
    }
}
