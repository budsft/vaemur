import QtQuick
import org.kde.kirigami as Kirigami
import io.github.budsft.vaemur

// An animated progress style: one shader from shaders/progress/, drawn over
// the dial grown by `pad` on each side so effects can reach past the ring.
// It asks FrameClock for frames only while live and visible; otherwise it
// shows a still frame and costs nothing.
ShaderEffect {
    id: fx

    property string style: "electric"
    property color color: Ui.accent
    property color color2: Util.shiftHue(color, 0.11)
    property color trackColor: "#20808080"
    property real progress: 1
    property real thickness: 8
    property real band: thickness
    property real pad: 24
    readonly property real size: Math.min(width, height)
    /// Moving (a running timer, motion allowed).
    property bool live: false
    property real energy: live ? 1 : 0.45
    Behavior on energy { NumberAnimation { duration: 450; easing.type: Easing.InOutSine } }
    property real time: frames.time
    /// How the arc ends, as for ProgressRing.
    property string ends: "round"
    readonly property real capRound: Util.capRound(ends)
    readonly property real capFade: ends === "fade" ? 1 : 0
    readonly property real onLight: Kirigami.Theme.backgroundColor.hslLightness > 0.5 ? 1 : 0

    fragmentShader: "qrc:/qt/qml/io/github/budsft/vaemur/shaders/progress-" + style + ".frag.qsb"
    blending: true

    FrameUser { id: frames; active: fx.live && fx.visible }
}
