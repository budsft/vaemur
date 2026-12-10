import QtQuick
import io.github.budsft.vaemur

// Orbit Converge: eight dots spiral in from outside and merge into the ring.
AnimBase {
    id: a
    duration: 1400
    readonly property real u: Util.easeOut(Util.seg(t, 0, 0.72))
    reveal: Util.easeInOut(Util.seg(t, 0.5, 1))
    contentOpacity: Util.seg(t, 0.35, 0.8)
    contentScale: 0.92 + 0.08 * Util.easeOut(Util.seg(t, 0.35, 0.9))

    Repeater {
        model: 24
        Rectangle {
            required property int index
            readonly property int dot: index % 8
            readonly property int trail: Math.floor(index / 8)
            readonly property real uu: Math.max(0, a.u - trail * 0.045)
            readonly property real ang: dot * Math.PI / 4 + uu * 1.25 * Math.PI
            readonly property real r: a.ringR * (1.75 - 0.75 * uu)
            x: a.c + r * Math.sin(ang) - width / 2
            y: a.c - r * Math.cos(ang) - height / 2
            width: a.thickness * (1.5 - 0.45 * uu) * (1 - trail * 0.28)
            height: width
            radius: width / 2
            color: a.accent
            opacity: Util.seg(a.t, 0, 0.12) * (1 - Util.seg(a.t, 0.68, 0.92)) * (1 - trail * 0.33)
        }
    }
}
