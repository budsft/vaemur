import QtQuick

// Shared inputs/outputs for the start animations. `t` runs 0 → 1 once.
Item {
    property var host: null
    property int duration: 1300

    readonly property real t: host ? host.t : 0
    readonly property real d: host ? host.dial : 100
    readonly property real c: d / 2
    readonly property real thickness: host ? host.thickness : 6
    readonly property real ringR: c - thickness / 2 - 1
    readonly property color accent: host ? host.accent : "#8b5cf6"
    readonly property real seed: host ? host.seed : 0

    property real reveal: 1
    property real ringOpacity: 1
    property real contentOpacity: 1
    property real contentScale: 1
}
