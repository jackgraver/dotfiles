// The desktop background: one image behind every window, filling the screen.

import Quickshell
import Quickshell.Wayland
import QtQuick

PanelWindow {
    id: win

    readonly property string source: Quickshell.env("HOME") + "/Pictures/Wallpapers/cr24qvlj3r8i1.png"

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Background
    WlrLayershell.namespace: "quickshell-wallpaper"
    mask: Region {}
    // Same as background_color in hypr/hyprland.lua, seen if the image is missing
    color: "#181715"

    Image {
        anchors.fill: parent
        source: "file://" + win.source
        sourceSize: Qt.size(win.width * win.devicePixelRatio, win.height * win.devicePixelRatio)
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
    }
}
