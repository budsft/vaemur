import QtQuick
import io.github.budsft.vaemur

// A time ("12:05", "+0:03") whose digits change with a little motion, in
// the style picked in Settings › Digits. Only the characters that change
// move, and only for a moment: a ticking timer animates for about 0.4 s of
// each second, an idle one not at all.
//
// Characters sit in slots counted from the right, so "10:00" → "9:59" keeps
// every slot in place and the leading "1" simply leaves.
Item {
    id: tt

    property string text
    property color color: "black"
    /// Decode flickers in this color while it scrambles.
    property color accent: color
    property font font
    /// A digit style (Util.digitStyles); defaults to the setting.
    property string style: Util.resolveDigits("inherit", "inherit", Ui.settings.digits, 0)
    readonly property bool animated: style !== "none" && Ui.motion > 0
    readonly property int duration: Math.min(900, Util.digitInfo(style).ms * Math.max(1, Ui.motion))

    implicitWidth: row.width
    implicitHeight: probe.implicitHeight
    Accessible.role: Accessible.StaticText
    Accessible.name: text

    Text {
        id: probe
        visible: false
        text: "0"
        font: tt.font
    }

    // Which way the time moved: +1 up (time added, or a finished timer
    // counting up), -1 down (the countdown). Worked out once per change,
    // by whichever slot asks first.
    property string lastText
    property string dirFor
    property int dir: -1
    function seconds(t) {
        return t.replace("+", "").split(":").reduce((a, x) => a * 60 + (+x || 0), 0)
    }
    function direction() {
        if (dirFor !== text) {
            dir = seconds(text) >= seconds(lastText) ? 1 : -1
            lastText = text
            dirFor = text
        }
        return dir
    }
    Component.onCompleted: {
        lastText = text
        dirFor = text
    }

    /// Where the old and new characters are at progress `t` (0..1) for the
    /// moving styles: y offset, opacity, scale, tilt (about the x axis) and
    /// spin (in the plane). `s` is -1 when the new digit comes from above.
    function pose(style, t, s, h) {
        const U = Util
        switch (style) {
        case "roll": {
            // An odometer drum: straight through a clipped window. It sets
            // off at once and glides to a stop.
            const e = U.easeGlide(t)
            return { oy: -s * h * e, oo: 1 - e * e, ny: s * h * (1 - e), no: 1 - (1 - e) * (1 - e) }
        }
        case "fade": {
            // The old digit swells and melts away as the new one condenses.
            const e = U.easeOut(t)
            return { oo: U.clamp01(1 - t * 1.7), os: 1 + 0.32 * e,
                     no: U.easeOut(U.seg(t, 0.12, 1)), ns: 0.72 + 0.28 * U.easeOutBack(t) }
        }
        case "drop": {
            // The new digit drops in and settles with a bounce; the old one
            // tips over and falls away.
            const b = U.easeOutBack(t)
            const f = U.easeIn(U.seg(t, 0, 0.7))
            return { oy: -s * h * 0.75 * f, oo: 1 - U.seg(t, 0.1, 0.7), spin: s * 14 * f,
                     ny: s * h * 0.9 * (1 - b), no: U.seg(t, 0, 0.35) }
        }
        case "drum": {
            // Digits printed round a turning drum, in perspective.
            const e = U.easeOut(t)
            const pn = s * (1 - e), po = -s * e
            return { oy: h * 0.5 * Math.sin(po * Math.PI / 2), oo: Math.cos(po * Math.PI / 2), otilt: -po * 90,
                     ny: h * 0.5 * Math.sin(pn * Math.PI / 2), no: Math.cos(pn * Math.PI / 2), ntilt: -pn * 90 }
        }
        default:
            return {}
        }
    }

    Row {
        id: row
        layoutDirection: Qt.RightToLeft

        Repeater {
            // A fixed number of slots, so a change of length never rebuilds
            // them (and their motion).
            model: Math.max(8, tt.text.length)

            delegate: Item {
                id: slot
                required property int index
                readonly property string ch: index < tt.text.length ? tt.text.charAt(tt.text.length - 1 - index) : ""
                /// The character on its way out, and the one last settled.
                property string was
                property string held
                property int dir: -1
                property int serial: 0
                property bool ready: false
                // Progress 0..1 of the current change, on Clock's beat, which
                // runs only while something moves.
                property bool moving: false
                property real startAt: 0
                readonly property real t: {
                    if (!moving || tt.duration <= 0)
                        return 1
                    const dt = Clock.beat - startAt
                    return Math.max(0, Math.min(1, dt * 1000 / tt.duration))
                }
                onTChanged: if (moving && t >= 1) Qt.callLater(settle)
                function settle() {
                    if (moving) {
                        moving = false
                        Clock.movers--
                    }
                }
                Component.onDestruction: settle()
                readonly property real h: cur.implicitHeight
                readonly property var p: moving && tt.style !== "flip" && tt.style !== "decode"
                                         ? tt.pose(tt.style, t, dir < 0 ? -1 : 1, h) : ({})

                width: cur.implicitWidth
                height: h
                visible: ch.length > 0 || moving
                clip: moving && tt.style === "roll"

                onChChanged: {
                    const d = tt.direction()
                    if (!ready || !tt.animated || !tt.visible) {
                        settle()
                        held = ch
                        return
                    }
                    was = held
                    held = ch
                    dir = d
                    serial++
                    startAt = Clock.beat
                    if (!moving) {
                        moving = true
                        Clock.movers++
                    }
                }
                Component.onCompleted: {
                    held = ch
                    ready = true
                }

                // The character on its way out.
                Text {
                    visible: slot.moving && slot.was.length > 0 && !flip.active && tt.style !== "decode"
                    text: slot.was
                    color: tt.color
                    font: tt.font
                    y: slot.p.oy || 0
                    opacity: slot.p.oo === undefined ? 1 : slot.p.oo
                    scale: slot.p.os || 1
                    rotation: slot.p.spin || 0
                    transform: Rotation {
                        origin.x: slot.width / 2
                        origin.y: slot.h / 2
                        axis { x: 1; y: 0; z: 0 }
                        angle: slot.p.otilt || 0
                    }
                }

                // The character now, settled or on its way in.
                Text {
                    id: cur
                    readonly property bool scrambling: slot.moving && tt.style === "decode" && /[0-9]/.test(slot.ch)
                    visible: !flip.active
                    text: scrambling ? String(Math.floor(Util.hash(slot.serial * 31 + slot.index, Math.floor(slot.t * 9)) * 10))
                                     : slot.ch
                    color: scrambling ? tt.accent : tt.color
                    font: tt.font
                    y: slot.p.ny || 0
                    opacity: scrambling ? 0.55 + 0.45 * Util.hash(slot.index, Math.floor(slot.t * 9))
                                        : (slot.p.no === undefined ? 1 : slot.p.no)
                    scale: slot.p.ns || 1
                    transform: Rotation {
                        origin.x: slot.width / 2
                        origin.y: slot.h / 2
                        axis { x: 1; y: 0; z: 0 }
                        angle: slot.p.ntilt || 0
                    }
                }

                // Split-flap: built only while a flip is under way. The top
                // half of the old character folds down, uncovering the new
                // one's top, and the new one's bottom half lands over the
                // old one's.
                Loader {
                    id: flip
                    active: slot.moving && tt.style === "flip"
                    sourceComponent: Item {
                        id: fl
                        readonly property real half: Math.round(slot.h / 2)
                        // The top flap falls (speeding up), then the bottom
                        // one lands with a little bounce. With no card
                        // behind them, the halves a real flap would hide
                        // fade instead.
                        readonly property real fall: Util.easeIn(Util.seg(slot.t, 0, 0.42))
                        readonly property real land: Util.easeOutBack(Util.seg(slot.t, 0.42, 1))
                        width: slot.width
                        height: slot.h

                        Half {
                            glyph: slot.ch; upper: true; cut: fl.half; font: tt.font; color: tt.color
                            width: fl.width; height: fl.half
                            opacity: Util.seg(slot.t, 0.1, 0.42)
                        }
                        Half {
                            glyph: slot.was; upper: false; cut: fl.half; font: tt.font; color: tt.color
                            width: fl.width; y: fl.half; height: slot.h - fl.half
                            opacity: 1 - Util.seg(slot.t, 0.45, 0.8)
                        }
                        Half {
                            visible: slot.t < 0.42
                            glyph: slot.was; upper: true; cut: fl.half; font: tt.font; color: tt.color
                            width: fl.width; height: fl.half
                            opacity: 1 - 0.6 * fl.fall
                            transform: Rotation {
                                origin.y: fl.half
                                axis { x: 1; y: 0; z: 0 }
                                angle: -90 * fl.fall
                            }
                        }
                        Half {
                            visible: slot.t >= 0.42
                            glyph: slot.ch; upper: false; cut: fl.half; font: tt.font; color: tt.color
                            width: fl.width; y: fl.half; height: slot.h - fl.half
                            opacity: 0.4 + 0.6 * Math.min(1, fl.land)
                            transform: Rotation {
                                origin.y: 0
                                axis { x: 1; y: 0; z: 0 }
                                angle: 90 * (1 - fl.land)
                            }
                        }
                    }
                }
            }
        }
    }

    /// The top or bottom half of a character, for Flip.
    component Half: Item {
        property string glyph
        property bool upper: true
        property real cut: 0
        property font font
        property color color
        clip: true
        Text {
            y: parent.upper ? 0 : -parent.cut
            text: parent.glyph
            font: parent.font
            color: parent.color
        }
    }
}
