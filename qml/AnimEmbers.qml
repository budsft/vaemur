import QtQuick
import io.github.budsft.vaemur

// Ember Burst: sparks fly outward from the ring with a little gravity and
// burn out.
AnimBase {
    id: a
    duration: 1350
    reveal: Util.easeOut(Util.seg(t, 0.04, 0.45))
    contentScale: 0.86 + 0.14 * Util.easeOutBack(Util.seg(t, 0.04, 0.5))
    contentOpacity: Util.seg(t, 0.05, 0.35)

    Rectangle {
        x: a.c - width / 2
        y: a.c - height / 2
        width: a.d * 0.9
        height: width
        radius: width / 2
        color: Qt.lighter(a.accent, 1.3)
        opacity: 0.22 * Util.bell(Util.seg(a.t, 0, 0.28))
    }

    Repeater {
        model: 28
        Rectangle {
            required property int index
            readonly property real h1: Util.hash(a.seed, index)
            readonly property real h2: Util.hash(a.seed, index + 50)
            readonly property real h3: Util.hash(a.seed, index + 99)
            readonly property real ang: 2 * Math.PI * index / 28 + (h1 - 0.5) * 0.45
            readonly property real u: Util.seg(a.t, h3 * 0.08, 0.72 + 0.28 * h2)
            readonly property real dist: a.ringR * 0.95 + a.d * (0.22 + 0.36 * h2) * Util.easeOut(u)
            x: a.c + dist * Math.sin(ang) - width / 2
            y: a.c - dist * Math.cos(ang) + a.d * 0.2 * u * u - height / 2
            width: Math.max(2.5, a.d * 0.032 * (0.55 + h3)) * (1 - 0.45 * u)
            height: width
            radius: width / 2
            color: index % 3 === 0 ? Qt.lighter(a.accent, 1.6) : a.accent
            opacity: u > 0 && u < 1 ? Math.pow(1 - u, 1.4) : 0
        }
    }
}
