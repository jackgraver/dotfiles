import Quickshell
import Quickshell.Wayland
import QtQuick

// A fixed-size transparent window centred over the bar, just big enough for the
// open dashboard and the margin around it. It never resizes; the mask limits
// clicks to the island.
PanelWindow {
    id: win

    readonly property alias island: islandItem
    property alias grabWindows: islandItem.grabWindows

    anchors.top: true
    implicitWidth: islandItem.roomW
    implicitHeight: islandItem.roomH
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.namespace: "shell-island"
    // Keyboard for typing a command, and for Esc on the dashboard
    WlrLayershell.keyboardFocus: islandItem.opened !== "" ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

    mask: Region { item: islandItem.mask }

    Island {
        id: islandItem
        screenName: win.screen?.name ?? ""
        // Full width: the centre stays put when the mode (and target width) changes
        width: parent.width
        height: parent.height
    }
}
