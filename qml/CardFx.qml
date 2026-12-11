import QtQuick
import org.kde.kirigami as Kirigami
import io.github.budsft.vaemur

// A card look: one shader from shaders/card/ filling a timer card's rounded
// rectangle. Still looks render once; the moving ones animate only while
// their timer runs and is on screen.
ShaderEffect {
    id: fx

    property string look: "glass"
    property color color: Ui.accent
    property color color2: Util.shiftHue(color, 0.11)
    property color base: Qt.tint(Kirigami.Theme.backgroundColor, Qt.alpha(Kirigami.Theme.textColor, 0.04))
    readonly property real w: width
    readonly property real h: height
    property real radius: 16
    /// Time left, 0..1 (Tide's water level).
    property real level: 1
    /// The timer runs and motion is allowed.
    property bool live: false
    readonly property bool moves: Util.cardMoves(look)
    property real energy: live ? 1 : 0
    Behavior on energy { NumberAnimation { duration: 500; easing.type: Easing.InOutSine } }
    property real time: live && moves ? FrameClock.time : 3.0
    readonly property real onLight: Kirigami.Theme.backgroundColor.hslLightness > 0.5 ? 1 : 0
    /// Where the timer's dial sits on the card (px); looks frame it.
    property real dialX: width / 2
    property real dialY: height * 0.46
    property real dialR: Math.min(width, height) * 0.36

    fragmentShader: "qrc:/qt/qml/io/github/budsft/vaemur/shaders/card-" + look + ".frag.qsb"
    blending: true

    FrameUser { active: fx.live && fx.moves && fx.visible }
}
