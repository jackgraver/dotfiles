//@ pragma UseQApplication
// Entry point: per monitor, a bar strip and the island's own window above it.

import Quickshell
import QtQuick

ShellRoot {
    Variants {
        model: Quickshell.screens

        Scope {
            id: perScreen
            property var modelData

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
