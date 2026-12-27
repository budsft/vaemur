import QtQuick
import io.github.budsft.vaemur

// The light of the close button (shaders/glow.frag), with or without an × in
// it, and without any behaviour: the window chrome animates it, Settings
// shows it as swatches.
ShaderEffect {
    /// One of Util.closeGlows.
    property string tone: "amber"
    /// 1 draws the ×, 0 leaves only the light.
    property real mark: 0

    readonly property var colors: Util.closeGlow(tone)

    // Uniforms.
    property real heat: 0
    property real flare: 0
    property real drift: 0
    /// Radius of the window corners the light must stay inside, and how far
    /// down the window ends.
    property real corner: 0
    property real foot: 10000
    /// Size of the lit area in the shader's own units; larger than the item
    /// draws it scaled down.
    property size area: Qt.size(width, height)
    /// Centre of the light (and the ×), in the same units.
    property point source: Qt.point(area.width - 24, 24)
    readonly property color rim: colors.rim
    readonly property color ember: colors.ember
    readonly property color body: colors.body
    readonly property color core: colors.core
    readonly property color wire: colors.wire
    readonly property color strokes: colors.strokes

    fragmentShader: "qrc:/qt/qml/io/github/budsft/vaemur/shaders/glow.frag.qsb"
}
