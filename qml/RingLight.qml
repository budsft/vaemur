import QtQuick
import org.kde.kirigami as Kirigami
import io.github.budsft.vaemur

// The light a dial casts on what it sits on: put it under the dial, filling
// the card. It moves only when the dial's arc does, so a still ring's light
// costs nothing.
ShaderEffect {
    id: light

    required property Dial dial
    /// "off", "soft" or "bright" (Util.ringLights).
    property string level: "off"
    /// The card's corner radius.
    property real radius: 0
    /// In the open (Focus), not on a card whose edges catch the light.
    property bool inOpen: false

    readonly property bool shape: dial.isShape && dial.progressStyle !== "segments"
    readonly property color color: dial.accent
    readonly property color color2: Util.shiftHue(dial.accent, 0.09)
    readonly property real w: width
    readonly property real h: height
    // A shape glows from its middle: a small ring of light behind it.
    readonly property real shapeBox: dial.textBelow ? dial.width * 0.7 : dial.width
    readonly property real cx: dial.x + dial.width / 2
    readonly property real cy: dial.y + (shape ? shapeBox / 2 : dial.height / 2)
    readonly property real arcR: shape ? shapeBox * 0.3 : dial.width / 2 - dial.band / 2 - 1
    readonly property real band: dial.band
    readonly property real progress: shape ? 1 : dial.litFraction
    readonly property real tube: dial.fancy ? 0 : 1
    // Under a shape it would run through the time.
    readonly property real mirrored: inOpen || shape ? 0 : 1
    readonly property real panel: inOpen ? 0 : 1
    readonly property real onLight: Kirigami.Theme.backgroundColor.hslLightness > 0.5 ? 1 : 0
    property real power: dial.running || dial.showFinished ? 1 : 0.5
    Behavior on power { NumberAnimation { duration: 450; easing.type: Easing.InOutSine } }
    readonly property real strength: Util.ringLight(level).strength * power
                                     * (shape ? 0.5 + 0.9 * dial.litFraction : 1)

    visible: level !== "off" && width > 0
    // In step with the ring, which blinks when finished.
    opacity: dial.ringOpacity
    Behavior on opacity {
        enabled: light.dial.showFinished
        OpacityAnimator { duration: 450; easing.type: Easing.InOutSine }
    }
    fragmentShader: "qrc:/qt/qml/io/github/budsft/vaemur/shaders/light.frag.qsb"
    blending: true
}
