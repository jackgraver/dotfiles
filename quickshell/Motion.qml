pragma Singleton

import Quickshell
import QtQuick

// How things move and how long they stay. Pick a value by what the motion is for,
// never by the number; MOTION.md says which to use when.
Singleton {
    // ---- effects: nothing changes place --------------------------------
    // Hover and press colors, a knob growing under the pointer
    readonly property int feedback: 120
    // Content appearing or leaving inside a shape that is already moving
    readonly property int fade: 160
    readonly property int ease: Easing.OutCubic

    // ---- springs: something changes size or place ----------------------
    // epsilon is in the animated property's units: pixels here
    readonly property var grow:   ({ spring: 4, damping: 0.36, epsilon: 0.4 })
    readonly property var shrink: ({ spring: 3, damping: 0.36, epsilon: 0.4 })
    // Opening something asked for with a key (launcher, run): quicker, barely any bounce
    readonly property var summon: ({ spring: 8, damping: 0.55, epsilon: 0.4 })
    readonly property var slide:  ({ spring: 4, damping: 0.4,  epsilon: 0.3 })
    // A bar following a 0-1 value
    readonly property var track:  ({ spring: 5, damping: 0.5,  epsilon: 0.005 })

    // A card starts to show once the island has grown this far towards fitting it
    readonly property real revealFrom: 0.75
    // …and for something asked for with a key, early and quickly: it's what you're waiting for
    readonly property real summonRevealFrom: 0.35
    readonly property int summonFade: 90

    // ---- emphasis: something new arrived -------------------------------
    readonly property int bumpIn: 110
    readonly property int bumpOut: 420
    readonly property real bumpOvershoot: 2.2

    // One pass of the light over something you're waiting for (dictation being written)
    readonly property int working: 1100

    // ---- dwell: how long things stay -----------------------------------
    readonly property int volumeShown: 1600
    readonly property int noteShown: 5000
    readonly property int criticalNoteShown: 10000
    // A screenshot offering to be edited or saved
    readonly property int shotShown: 7000
    // A pointer that leaves the open dashboard for this long closes it
    readonly property int leaveGrace: 250
    // A second click within this long confirms a drastic action (shut down)
    readonly property int confirmWindow: 3000
    // Values that arrive at startup don't flash the island
    readonly property int startupQuiet: 2000
}
