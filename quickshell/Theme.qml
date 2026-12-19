pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick

// One place for colors, fonts and sizes. Backgrounds come from a palette
// (switch live with `qs ipc call theme palette <name>`); the pink accents stay.
Singleton {
    id: theme

    property string palette: "neutral"
    readonly property var palettes: ({
        // Mocha, the dark theme of ~/Projects/portfolio
        mocha:   { bg: "#231f1d", surface: "#2c2724", surfaceHi: "#36302b", dim: "#463e38", text: "#f1ead8", muted: "#9a8e82" },
        // simple-track's dark neutrals
        neutral: { bg: "#181715", surface: "#242321", surfaceHi: "#2d2c2a", dim: "#3d3c3a", text: "#e6e3dc", muted: "#a3a19a" },
        plum:    { bg: "#15111a", surface: "#201a27", surfaceHi: "#2b2334", dim: "#3b3146", text: "#f5eaf3", muted: "#a596b0" },
    })
    readonly property var p: palettes[palette] ?? palettes.neutral

    readonly property color bg:         p.bg
    readonly property color surface:    p.surface
    readonly property color surfaceHi:  p.surfaceHi
    readonly property color dim:        p.dim
    readonly property color text:       p.text
    readonly property color muted:      p.muted
    readonly property color accent:     "#eeaee0"
    readonly property color accentDeep: "#d77cc4"
    readonly property color violet:     "#b49bff"
    readonly property color cyan:       "#7fd8ff"
    readonly property color alert:      "#ff9e7a"
    // Battery running low (warn), then nearly empty (critical); alert sits between
    readonly property color warn:       "#f2cf86"
    readonly property color critical:   "#ff6f7d"

    readonly property string sans:  "Adwaita Sans"
    readonly property string mono:  "JetBrains Mono"
    readonly property string icons: "Font Awesome 7 Free"

    readonly property url avatar: Qt.resolvedUrl("assets/avatar.svg")

    readonly property int barHeight:  36
    readonly property int pillHeight: 26

    IpcHandler {
        target: "theme"
        function palette(name: string): string {
            if (!(name in theme.palettes)) return "palettes: " + Object.keys(theme.palettes).join(", ");
            theme.palette = name;
            return name;
        }
    }
}
