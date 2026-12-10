import QtQuick
import io.github.budsft.vaemur

// Ripple Bloom: three soft rings bloom outward from the dial and fade.
AnimBase {
    id: a
    duration: 1400
    reveal: Util.easeOut(Util.seg(t, 0.05, 0.6))
    contentOpacity: Util.seg(t, 0.12, 0.5)
    contentScale: 0.9 + 0.1 * Util.easeOutBack(Util.seg(t, 0.08, 0.6))

    Rectangle {
        x: a.c - width / 2
        y: a.c - height / 2
        width: a.d * 0.8
        height: width
        radius: width / 2
        color: a.accent
        opacity: 0.16 * Util.bell(Util.seg(a.t, 0, 0.45))
    }

    Repeater {
        model: 3
        Rectangle {
            required property int index
            readonly property real u: Util.seg(a.t, index * 0.14, index * 0.14 + 0.66)
            readonly property real e: Util.easeOut(u)
            x: a.c - width / 2
            y: a.c - height / 2
            width: a.d * (0.72 + 0.78 * e)
            height: width
            radius: width / 2
            color: "transparent"
            border.color: a.accent
            border.width: Math.max(1.2, a.thickness * 0.7 * (1 - u))
            opacity: u > 0 && u < 1 ? 0.75 * (1 - u) : 0
        }
    }
}
