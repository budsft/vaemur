import QtQuick
import io.github.budsft.vaemur

// Liquid Rise: the dial fills with a wavy liquid, then drains into the ring.
AnimBase {
    id: a
    duration: 1500
    reveal: Util.easeInOut(Util.seg(t, 0.45, 1))
    contentOpacity: Util.seg(t, 0.55, 0.85)

    ShaderEffect {
        readonly property real inset: a.thickness + 3
        x: inset
        y: inset
        width: a.d - 2 * inset
        height: width
        property color color: Qt.alpha(a.accent, 0.6)
        property real level: a.t < 0.5 ? Util.easeOut(Util.seg(a.t, 0, 0.5)) * 0.92
                                        : 0.92 * (1 - Util.easeIn(Util.seg(a.t, 0.5, 1)))
        property real phase: a.t * 15
        property real size: width
        fragmentShader: "qrc:/qt/qml/io/github/budsft/vaemur/shaders/liquid.frag.qsb"
    }
}
