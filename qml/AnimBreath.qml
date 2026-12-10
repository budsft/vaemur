import QtQuick
import io.github.budsft.vaemur

// Breath: the dial inhales, glows, and settles.
AnimBase {
    id: a
    duration: 1600
    contentScale: t < 0.5 ? Util.lerp(0.9, 1.06, Util.easeInOut(t / 0.5))
                          : Util.lerp(1.06, 1, Util.easeInOut((t - 0.5) / 0.5))
    contentOpacity: Util.seg(t, 0, 0.3)
    ringOpacity: 0.35 + 0.65 * Util.easeOut(Util.seg(t, 0, 0.55))
    reveal: Util.easeOut(Util.seg(t, 0, 0.5))

    Repeater {
        model: 2
        Rectangle {
            required property int index
            readonly property real u: Util.seg(a.t, index * 0.18, 0.8 + index * 0.2)
            x: a.c - width / 2
            y: a.c - height / 2
            width: a.d * (0.85 + 0.4 * Util.easeOut(u))
            height: width
            radius: width / 2
            color: a.accent
            opacity: (index ? 0.1 : 0.2) * Util.bell(u)
        }
    }
}
