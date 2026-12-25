import QtQuick
import qs
import qs.components

// One thing the island can grow into. A stage says when it wants to show, how big the
// island gets and what a click does; Island.qml shows the first in its `stages` list
// that wants to, and does the growing, placing and fading.
//
// To add one: a file with a Stage in it, and a line in Island.qml's `stages`. If a key
// opens it, also `summoned: true`, a GlobalShortcut in shell.qml and a Hyprland bind.
Card {
    id: stage

    // What the island's mode is called while this shows
    required property string name
    required property var isl

    // Opened on purpose (isl.toggle(name)): has the keyboard, and stays until it's closed
    // by Esc, a click outside or a click on the top row
    property bool summoned: false
    property bool wanted: summoned && isl.opened === name
    // Asked for with a key: opens on the quicker spring and shows sooner
    property bool quick: false

    // The island's width while this shows, and what is left free around the content.
    // `body` (from Card) is how far it reaches below the top row.
    property real islandW: 440
    property real side: 14
    property real topGap: 6

    // Just summoned; take the keyboard
    function open() { parent.forceActiveFocus(); }
    // Something was summoned over it: a stage that shows for a while gives up its turn
    function drop() {}
    // Clicked; true if that did something. Otherwise the dashboard opens.
    function click() { return false; }
    // More for `qs ipc call island state`, for tests
    function report() { return {}; }

    active: isl.stage === stage
    openBody: isl.openBody
    revealFrom: quick ? Motion.summonRevealFrom : Motion.revealFrom
    fade: quick ? Motion.summonFade : Motion.fade

    // A fixed size, centred on the island and not on the springing shape, so its layout
    // never changes while the island springs
    x: Math.round((isl.width - width) / 2) - (parent?.x ?? 0)
    y: Theme.pillHeight + topGap
    width: islandW - 2 * side
    height: implicitHeight
}
