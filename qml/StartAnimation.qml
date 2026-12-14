import QtQuick
import io.github.budsft.vaemur

// Plays one of the start animations over a dial. The animation component
// is loaded only for the ~1.3 s it runs, then released.
Item {
    id: host

    property color accent: Ui.accent
    property real thickness: 8
    property string timeText: ""
    property real fontSize: 20
    property real textCenterY: height / 2
    property real t: 0
    property real seed: 0
    readonly property real dial: Math.min(width, height)
    readonly property bool playing: loader.item !== null

    // What the dial should show while an animation runs.
    readonly property real reveal: loader.item ? loader.item.reveal : 1
    readonly property real ringOpacity: loader.item ? loader.item.ringOpacity : 1
    readonly property real contentOpacity: loader.item ? loader.item.contentOpacity : 1
    readonly property real contentScale: loader.item ? loader.item.contentScale : 1

    readonly property var files: ({
        ripple: "AnimRipple.qml",
        comet: "AnimComet.qml",
        iris: "AnimIris.qml",
        embers: "AnimEmbers.qml",
        liquid: "AnimLiquid.qml",
        aurora: "AnimAurora.qml",
        orbit: "AnimOrbit.qml",
        cascade: "AnimCascade.qml",
        breath: "AnimBreath.qml",
        constellation: "AnimConstellation.qml"
    })

    /// Plays `kind`; returns how long it runs (ms), or 0 when nothing plays.
    function play(kind) {
        if (!kind || !files[kind] || Ui.motion <= 0)
            return 0
        stop()
        host.seed = Math.random() * 1000
        host.t = 0
        loader.setSource(files[kind], { host: host })
        if (!loader.item)
            return 0
        runner.duration = loader.item.duration * Math.min(2, Math.max(0.5, Ui.motion))
        runner.restart()
        return runner.duration
    }

    function stop() {
        runner.stop()
        loader.source = ""
    }

    Loader {
        id: loader
        anchors.fill: parent
    }

    NumberAnimation {
        id: runner
        target: host
        property: "t"
        from: 0
        to: 1
        easing.type: Easing.Linear
        onFinished: loader.source = ""
    }
}
