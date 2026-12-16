import QtQuick

// A SpringAnimation with one of Motion's presets: Spring { preset: Motion.slide }
SpringAnimation {
    property var preset: Motion.slide
    spring: preset.spring
    damping: preset.damping
    epsilon: preset.epsilon
}
