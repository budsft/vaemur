import QtQuick
import org.kde.kirigami as Kirigami
import io.github.budsft.vaemur

// A progress shape: one shader from shaders/shape/ drawing the time left as
// a picture (an hourglass, a moon, a candle...). It moves only while its
// timer runs and is on screen.
ShaderEffect {
    id: fx

    property string shape: "hourglass"
    property color color: Ui.accent
    property color color2: Util.shiftHue(color, 0.11)
    property color ink: Kirigami.Theme.textColor
    readonly property real size: Math.min(width, height)
    /// Time left, 0..1.
    property real level: 1
    property bool finished: false
    /// `level` follows a breathing routine's steps (Breath), rather than
    /// the time left.
    property bool guidedBreath: false
    readonly property real guided: guidedBreath ? 1 : 0
    readonly property real done: finished ? 1 : 0
    property bool live: false
    property real energy: live ? 1 : 0
    Behavior on energy { NumberAnimation { duration: 450; easing.type: Easing.InOutSine } }
    property real time: frames.time
    readonly property real onLight: Kirigami.Theme.backgroundColor.hslLightness > 0.5 ? 1 : 0

    fragmentShader: "qrc:/qt/qml/io/github/budsft/vaemur/shaders/shape-" + shape + ".frag.qsb"
    blending: true

    FrameUser { id: frames; active: fx.live && fx.visible }
}
