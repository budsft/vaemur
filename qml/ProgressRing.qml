import QtQuick

// The countdown ring, drawn by one small fragment shader.
ShaderEffect {
    property color color: "#8b5cf6"
    property color trackColor: "#20808080"
    property real progress: 1
    property real thickness: 8
    readonly property real size: Math.min(width, height)
    property real glow: 0
    /// How the arc ends: "flat", "soft" (rounded corners) or "round".
    property string ends: "flat"
    readonly property real capRound: ends === "round" ? 1 : (ends === "soft" ? 0.45 : 0)

    fragmentShader: "qrc:/qt/qml/io/github/budsft/vaemur/shaders/ring.frag.qsb"
    blending: true
}
