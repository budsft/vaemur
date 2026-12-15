import QtQuick
import io.github.budsft.vaemur

// Aurora Sweep: a conic shimmer circles the ring once in the accent hues.
AnimBase {
    id: a
    duration: 1500
    ringOpacity: 1 - 0.55 * Util.bell(t)
    contentScale: 0.96 + 0.04 * Util.easeOut(Util.seg(t, 0, 0.6))
    contentOpacity: Util.seg(t, 0, 0.4)

    ShaderEffect {
        anchors.fill: parent
        property color colorA: Qt.lighter(a.accent, 1.35)
        // No color has no hue to turn: stay gray.
        property color colorB: a.accent.hslHue < 0 ? Qt.lighter(a.accent, 1.15)
            : Qt.hsla((a.accent.hslHue + 0.18) % 1, Math.max(0.5, a.accent.hslSaturation), 0.6, 1)
        property real angle: Util.easeInOut(a.t) * 1.35
        property real intensity: Math.min(1, Util.bell(a.t) * 1.4)
        property real thickness: a.thickness
        property real size: width
        fragmentShader: "qrc:/qt/qml/io/github/budsft/vaemur/shaders/aurora.frag.qsb"
    }
}
