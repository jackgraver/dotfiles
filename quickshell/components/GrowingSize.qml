import QtQuick
import qs

// A size that springs to `to`: bind `to`, draw `at`. Growing uses a stiffer (faster)
// spring than shrinking.
QtObject {
    id: size
    property real to
    property real at: to
    property var growth: Motion.grow
    property bool growing: false
    onToChanged: growing = to > at
    Behavior on at { Spring { preset: size.growing ? size.growth : Motion.shrink } }
}
