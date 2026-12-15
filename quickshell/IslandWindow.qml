import Quickshell
import Quickshell.Wayland
import QtQuick

// A fixed-size transparent window centred over the bar, just big enough for the
// open dashboard plus the squeeze. It never resizes; the mask limits clicks to
// the island.
PanelWindow {
    id: win

    readonly property alias island: islandItem
    property alias grabWindows: islandItem.grabWindows

    anchors.top: true
    implicitWidth: islandItem.dashW + 60
    implicitHeight: Theme.barHeight + Theme.cardRoom
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.namespace: "shell-island"
    // Take the keyboard only while the dashboard is open (for Esc)
    WlrLayershell.keyboardFocus: islandItem.dashOpen ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

    mask: Region { item: islandItem.mask }

    Island {
        id: islandItem
        // Full width: the centre stays put when the mode (and target width) changes
        width: parent.width
        y: 0
    }
}
