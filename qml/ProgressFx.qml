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
    property real pad: 24
    readonly property real size: Math.min(width, height)
    /// Moving (a running timer, motion allowed).
    property bool live: false
    property real energy: live ? 1 : 0.45
    Behavior on energy { NumberAnimation { duration: 450; easing.type: Easing.InOutSine } }
    property real time: live ? FrameClock.time : 2.4
    readonly property real onLight: Kirigami.Theme.backgroundColor.hslLightness > 0.5 ? 1 : 0

    fragmentShader: "qrc:/qt/qml/io/github/budsft/vaemur/shaders/progress-" + style + ".frag.qsb"
    blending: true

    readonly property bool wantsFrames: live && visible
    property bool registered: false
    function sync(want) {
        if (want === registered)
            return
        FrameClock.users += want ? 1 : -1
        registered = want
    }
    onWantsFramesChanged: sync(wantsFrames)
    Component.onCompleted: sync(wantsFrames)
    Component.onDestruction: sync(false)
}
