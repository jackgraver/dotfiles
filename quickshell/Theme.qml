pragma Singleton

import Quickshell
import QtQuick

// One place for colors, fonts and sizes. The "orb" palette comes from the
// avatar (assets/avatar.svg); the lock screen and Hyprland borders use it too.
Singleton {
    readonly property color bg:         "#15111a"
    readonly property color surface:    "#201a27"
    readonly property color surfaceHi:  "#2b2334"
    readonly property color dim:        "#3b3146"
    readonly property color text:       "#f5eaf3"
    readonly property color muted:      "#a596b0"
    readonly property color accent:     "#eeaee0"
    readonly property color accentDeep: "#d77cc4"
    readonly property color violet:     "#b49bff"
    readonly property color cyan:       "#7fd8ff"
    readonly property color alert:      "#ff9e7a"

    readonly property string sans:  "Adwaita Sans"
    readonly property string mono:  "JetBrains Mono"
    readonly property string icons: "Font Awesome 7 Free"

    readonly property url avatar: Qt.resolvedUrl("assets/avatar.svg")

    readonly property int barHeight:  36
    readonly property int pillHeight: 26
    // Room under the bar the island can grow into
    readonly property int cardRoom:   400
}
