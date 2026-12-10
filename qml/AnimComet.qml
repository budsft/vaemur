import QtQuick
import io.github.budsft.vaemur

// Comet Sweep: a glowing head with a fading tail runs once around the
// ring, laying down the arc behind it.
AnimBase {
    id: a
    duration: 1300
    readonly property real sweep: Util.easeInOut(Util.seg(t, 0, 0.82))
    readonly property real fade: 1 - Util.seg(t, 0.8, 1)
    reveal: sweep
    contentOpacity: Util.seg(t, 0.3, 0.8)

    function px(angle, r) { return a.c + r * Math.sin(angle) }
    function py(angle, r) { return a.c - r * Math.cos(angle) }

    Repeater {
        model: 12
        Rectangle {
            required property int index
            readonly property real ang: Math.max(0, a.sweep * 2 * Math.PI - index * 0.07)
            readonly property real s: a.thickness * (1.5 - index * 0.09)
            x: a.px(ang, a.ringR) - width / 2
            y: a.py(ang, a.ringR) - height / 2
            width: Math.max(1, s)
            height: width
            radius: width / 2
            color: index === 0 ? Qt.lighter(a.accent, 1.45) : a.accent
            opacity: a.fade * (1 - index / 12) * (a.sweep > 0.002 ? 1 : 0)
        }
    }

    // soft halo around the head
    Rectangle {
        readonly property real ang: a.sweep * 2 * Math.PI
        x: a.px(ang, a.ringR) - width / 2
        y: a.py(ang, a.ringR) - height / 2
        width: a.thickness * 5
        height: width
        radius: width / 2
        color: a.accent
        opacity: 0.22 * a.fade * Util.seg(a.t, 0, 0.1)
    }
}
