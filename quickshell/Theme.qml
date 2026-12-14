pragma Singleton

import Quickshell
import QtQuick

// One place for colors, fonts and sizes. Same palette as the lock screen.
Singleton {
    readonly property color bg:        "#000000"
    readonly property color surface:   "#16161e"
    readonly property color surfaceHi: "#202230"
    readonly property color text:      "#c0caf5"
    readonly property color muted:     "#565f89"
    readonly property color dim:       "#33364a"
    readonly property color accent:    "#7aa2f7"
    readonly property color alert:     "#f7768e"

    readonly property string sans:  "Adwaita Sans"
    readonly property string mono:  "JetBrains Mono"
    readonly property string icons: "Font Awesome 7 Free"

    readonly property int barHeight:  36
    readonly property int pillHeight: 26
    // Room under the bar the island can grow into
    readonly property int cardRoom:   380
}
