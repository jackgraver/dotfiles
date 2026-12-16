import QtQuick
import qs

// Content the island grows to hold. `progress` (0-1) is how far it is shown, and
// opacity, visibility and input all follow it. It rises with the island's own growth
// once the body is `revealFrom` of the way to fitting the card, and falls with a
// fade once the card stops being active.
Item {
    id: card

    property bool active
    // Body height the card needs, and the island body's height right now. 0 means the
    // card lives in the top row and needs no room.
    property real body: 0
    property real openBody: 0
    // When it starts to show, and how fast it fades
    property real revealFrom: Motion.revealFrom
    property int fade: Motion.fade

    readonly property real room: body <= 0 ? 1
        : Math.max(0, Math.min(1, (openBody / body - revealFrom) / (1 - revealFrom)))
    // Only ever rises while active, so the spring dipping back after its overshoot
    // doesn't flicker the content
    property real reached: 0
    function reach() { if (active) reached = Math.max(reached, room); }
    onRoomChanged: reach()
    onActiveChanged: reach()

    property real presence: active ? 1 : 0
    Behavior on presence { Fade { duration: card.fade } }
    onPresenceChanged: if (presence === 0) reached = 0

    readonly property real progress: presence * reached

    opacity: progress
    visible: progress > 0
    // A card on its way out doesn't take clicks meant for the one coming in
    enabled: active
}
