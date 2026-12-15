import QtQuick
import org.kde.kirigami as Kirigami
import io.github.budsft.vaemur

// The countdown ring, drawn by one small fragment shader.
ShaderEffect {
    property color color: "#8b5cf6"
    property color trackColor: "#20808080"
    property real progress: 1
    property real thickness: 8
    readonly property real size: Math.min(width, height)
    property real glow: 0
    /// Lit like a neon tube (with a RingLight under it).
    property real tube: 0
    readonly property real onLight: Kirigami.Theme.backgroundColor.hslLightness > 0.5 ? 1 : 0
    /// How the arc ends: "flat", "soft" (rounded corners), "round" or
    /// "fade" (dissolving).
    property string ends: "flat"
    readonly property real capRound: Util.capRound(ends)
    readonly property real capFade: ends === "fade" ? 1 : 0

    fragmentShader: "qrc:/qt/qml/io/github/budsft/vaemur/shaders/ring.frag.qsb"
    blending: true
}
