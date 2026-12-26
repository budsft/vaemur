import QtQuick
import QtQuick.Window
import org.kde.kirigami as Kirigami
import io.github.budsft.vaemur

// Ring + time + subtitle + the start-animation layer. Shared by every view.
Item {
    id: dial

    property color accent: Ui.accent
    property real fraction: 1
    property bool running: false
    property bool finished: false
    property string timeText: "0:00"
    property string subtitle: ""
    /// The subtitle is a routine's step ("Inhale"): show it in the accent.
    property bool subtitleStrong: false
    /// For the Breath shape (see TimerItem.breathMode), with the countdown's
    /// end and length so the orb can move every frame, not every second.
    property string breathMode: "free"
    property double endMs: 0
    property double spanMs: 0
    readonly property bool breathing: progressStyle === "breath"
    readonly property real liveFraction: breathing && running && spanMs > 0
        ? (FrameClock.time, Math.max(0, Math.min(1, (endMs - Date.now()) / spanMs)))
        : shownFraction
    readonly property real breathLevel: {
        const ease = x => 0.5 - 0.5 * Math.cos(Math.PI * x)
        switch (breathMode) {
        case "in": return ease(1 - liveFraction)
        case "out": return ease(liveFraction)
        case "high": return 1
        case "low": return 0
        default: return liveFraction
        }
    }
    /// A ring width at Thick: the unit for effects. `band` is the ring's
    /// own width at the chosen thickness.
    property real thickness: Math.max(3, Math.round(width * 0.046))
    readonly property real band: Math.max(2, thickness * Ui.ringWeight.band)
    property real textScale: 1
    property bool showText: true
    /// "classic" (the still ring) or an animated style (ProgressFx.qml).
    property string progressStyle: "classic"
    /// How the time's digits change (TimeText): a style, Random resolved.
    property string digitStyle: Util.resolveDigits("inherit", "inherit", Ui.settings.digits, 0)
    readonly property bool fancy: progressStyle.length > 0 && progressStyle !== "classic"
    /// A shape (hourglass, moon...) instead of a ring.
    readonly property bool isShape: Util.progressIsShape(progressStyle)
    /// The time goes under the picture rather than inside it.
    readonly property bool textBelow: isShape && showText && Util.progressTextBelow(progressStyle)
    readonly property alias startAnimation: sa
    /// A RingLight shines from this dial: the Classic ring becomes a tube.
    property bool lit: false
    /// How much of the ring shows, and how strongly, for that light.
    readonly property real litFraction: (showFinished ? 1 : shownFraction) * sa.reveal
    readonly property real ringOpacity: sa.ringOpacity * (showFinished && (Math.floor(Clock.now / 1000) % 2) ? 0.35 : 1)
    readonly property bool animating: sa.playing

    implicitWidth: 160
    implicitHeight: implicitWidth

    // The ring moves only when its arc would move by a couple of device
    // pixels, so a long timer doesn't redraw every second. Visible jumps
    // ease; the smooth-ring setting glides continuously instead.
    readonly property real steps: Math.max(60, Math.PI * width * Screen.devicePixelRatio / 2)
    readonly property real target: Math.round(fraction * steps) / steps
    property real shownFraction: 1
    property bool settled: false

    // Short timers, where a second moves the arc a long way, glide instead:
    // linearly, to where they'll be at the timer's next whole second, so
    // the ring moves without pause and reaches empty right at the end.
    readonly property bool glides: running && settled && Ui.motion > 0 && endMs > 0 && spanMs > 0
                                   && 1000 / spanMs * steps * 2 >= 20
    function glide() {
        if (!glides || refilling)
            return false
        const left = endMs - Date.now()
        if (left <= 0)
            return false
        // Yet to count (held for its start animation, or in the pause before
        // a routine's step): stay full until it does, then glide on.
        const held = left - spanMs
        let d = held > 0 ? held : left % 1000
        if (held <= 0 && d < 60)
            d += 1000
        d = Math.min(d, left)
        ease.stop()
        ease.from = shownFraction
        ease.to = Math.max(0, Math.min(1, (left - d) / spanMs))
        ease.duration = d
        ease.easing.type = Easing.Linear
        ease.start()
        return true
    }
    onGlidesChanged: if (glides) Qt.callLater(glide)
    // The end moved without the arc's target changing (a start held for its
    // animation, time added): glide toward the new end.
    onEndMsChanged: if (glides) Qt.callLater(glide)

    // The arc jumping up (a routine's next step or round, a repeat, a
    // snooze) refills in one quick sweep, to the time on display: full at
    // a step's first second, as its clock reads the whole step. The glide
    // then drains that second's arc by the next tick, where ring and clock
    // agree again. Gliding straight up instead took a whole second and
    // never showed the arc full. A pause before the step gives the sweep
    // more time, and leaves the ring full for a moment before it drains.
    property bool refilling: false
    readonly property int refillMs: 300
    readonly property int slowRefillMs: 1200
    function refill() {
        let to = target
        const held = spanMs > 0 && endMs > 0 ? endMs - Date.now() - spanMs : 0
        if (glides) {
            const shown = Util.secondsLeft(endMs - Date.now()) * 1000
            to = Math.max(0, Math.min(1, shown / spanMs))
        }
        ease.stop()
        refilling = true
        ease.from = shownFraction
        ease.to = to
        ease.duration = Math.max(refillMs, Math.min(slowRefillMs, held * 0.7))
        ease.easing.type = Easing.OutCubic
        ease.start()
    }
    function refilled() {
        if (!refilling)
            return
        refilling = false
        if (glide())
            return
        if (Math.abs(target - shownFraction) * steps * 2 >= 1) {
            ease.from = shownFraction
            ease.to = target
            ease.duration = 260
            ease.easing.type = Easing.OutCubic
            ease.start()
        }
    }

    onTargetChanged: {
        // More than the clock running a little ahead of the arc explains.
        const slack = Math.max(0.02, spanMs > 0 ? Math.min(0.5, 300 / spanMs) : 0)
        const jumpPx = (target - shownFraction) * steps * 2
        if (settled && running && Ui.motion > 0 && jumpPx >= 6 && target - shownFraction > slack) {
            // Once the end and the length have both changed.
            refilling = true
            Qt.callLater(refill)
            return
        }
        // Mid-sweep, the sweep's end hands over to the glide or the target.
        if (refilling)
            return
        if (glide())
            return
        // Running out: the ring drains all the way rather than snapping.
        if (target === 0 && settled && shownFraction > 0 && Ui.motion > 0) {
            ease.from = shownFraction
            ease.to = 0
            ease.duration = 420
            ease.easing.type = Easing.OutCubic
            ease.restart()
            return
        }
        const smooth = Ui.settings.smooth_ring
        const deltaPx = Math.abs(target - shownFraction) * steps * 2
        if (!settled || !running || Ui.motion <= 0 || (!smooth && deltaPx < 6)) {
            ease.stop()
            shownFraction = target
            return
        }
        ease.from = shownFraction
        ease.to = target
        ease.duration = smooth ? 1000 : 260
        ease.easing.type = smooth ? Easing.Linear : Easing.OutCubic
        ease.restart()
    }
    Component.onCompleted: {
        shownFraction = target
        Qt.callLater(() => dial.settled = true)
    }
    NumberAnimation {
        id: ease
        target: dial
        property: "shownFraction"
        onFinished: dial.refilling ? dial.refilled() : dial.glide()
    }

    // A timer that just ran out lands first: the time reads 0:00 while the
    // ring drains to empty, then the finished look (a full, pulsing ring and
    // the time since) takes over.
    property bool landing: false
    readonly property bool showFinished: finished && !landing
    readonly property string shownTime: finished && landing ? "0:00" : timeText
    onFinishedChanged: {
        if (finished && settled) {
            landing = true
            landed.restart()
        } else if (!finished) {
            landing = false
        }
    }
    Timer {
        id: landed
        interval: 900
        onTriggered: dial.landing = false
    }

    // Halo behind a finished timer (behind the picture, for a shape with
    // the time below it).
    Rectangle {
        readonly property real box: dial.textBelow ? dial.width * 0.7 : dial.width
        x: (dial.width - width) / 2
        y: (dial.textBelow ? box : dial.height) / 2 - height / 2
        width: box * 0.86
        height: width
        radius: width / 2
        color: dial.accent
        opacity: dial.showFinished ? 0.13 : 0
        Behavior on opacity { NumberAnimation { duration: 300 } }
    }

    Item {
        id: ringLayer
        anchors.fill: parent
        opacity: dial.ringOpacity
        Behavior on opacity {
            enabled: dial.showFinished
            OpacityAnimator { duration: 450; easing.type: Easing.InOutSine }
        }

        ProgressRing {
            anchors.fill: parent
            visible: !dial.fancy
            color: dial.accent
            trackColor: Qt.alpha(Kirigami.Theme.textColor, 0.09)
            thickness: dial.band
            progress: dial.litFraction
            glow: dial.running ? 0.45 : 0
            tube: dial.lit ? (dial.running || dial.showFinished ? 1 : 0.45) : 0
            Behavior on tube { NumberAnimation { duration: 450; easing.type: Easing.InOutSine } }
            ends: Ui.settings.ring_ends || "flat"
        }

        // A shape fills the dial, or its top part when the time sits below.
        Item {
            id: shapeBox
            anchors.horizontalCenter: parent.horizontalCenter
            width: dial.textBelow ? dial.width * 0.7 : dial.width
            height: width
            Loader {
                anchors.fill: parent
                active: dial.isShape
                sourceComponent: ShapeFx {
                    shape: dial.progressStyle
                    color: dial.accent
                    level: dial.showFinished ? 0 : (dial.breathing ? dial.breathLevel : dial.shownFraction)
                    guidedBreath: dial.breathing && dial.breathMode !== "free"
                    finished: dial.showFinished
                    live: dial.running && Ui.motion > 0
                }
            }
        }

        Loader {
            id: fxLoader
            // Effects reach about three ring widths past the ring.
            readonly property real pad: dial.thickness * 3
            anchors.fill: parent
            anchors.margins: -pad
            active: dial.fancy && !dial.isShape
            sourceComponent: ProgressFx {
                style: dial.progressStyle
                color: dial.accent
                trackColor: Qt.alpha(Kirigami.Theme.textColor, 0.09)
                thickness: dial.thickness * Ui.ringWeight.effect
                band: dial.band
                pad: fxLoader.pad
                progress: dial.litFraction
                live: dial.running && Ui.motion > 0
                ends: Ui.settings.animated_ring_ends || "round"
            }
        }
    }

    Column {
        id: textColumn
        anchors.centerIn: dial.textBelow ? undefined : parent
        anchors.horizontalCenter: dial.textBelow ? parent.horizontalCenter : undefined
        // Under the shape (0.7 of the width tall) when the time sits below.
        anchors.top: dial.textBelow ? parent.top : undefined
        anchors.topMargin: dial.width * 0.72
        spacing: dial.width * 0.01
        visible: dial.showText
        opacity: sa.contentOpacity
        scale: sa.contentScale

        TimeText {
            id: timeLabel
            anchors.horizontalCenter: parent.horizontalCenter
            text: dial.shownTime
            color: Kirigami.Theme.textColor
            accent: dial.accent
            style: dial.digitStyle
            font.pixelSize: Math.max(10, dial.width * (dial.textBelow ? (dial.shownTime.length > 7 ? 0.105 : dial.shownTime.length > 5 ? 0.12 : 0.15)
                                                                  : (dial.shownTime.length > 7 ? 0.165 : dial.shownTime.length > 5 ? 0.19 : 0.235)) * dial.textScale)
            font.weight: Font.Medium
            font.features: { "tnum": 1 }
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            visible: text.length > 0 && dial.width > 90
            text: dial.subtitle
            color: dial.finished || dial.subtitleStrong ? dial.accent : Kirigami.Theme.disabledTextColor
            font.pixelSize: Math.max(9, dial.width * (dial.textBelow ? 0.062 : 0.075) * (dial.subtitleStrong ? 1.25 : 1) * dial.textScale)
            font.weight: dial.finished || dial.subtitleStrong ? Font.DemiBold : Font.Normal
        }
    }

    StartAnimation {
        id: sa
        anchors.fill: parent
        accent: dial.accent
        thickness: dial.band
        timeText: dial.timeText
        fontSize: timeLabel.font.pixelSize
        textCenterY: textColumn.y + timeLabel.y + timeLabel.height / 2
    }
}
