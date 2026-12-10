import QtQuick
import io.github.budsft.vaemur

// Constellation: stars appear around the ring and link up with fine lines,
// then dissolve into the arc.
AnimBase {
    id: a
    duration: 1500
    readonly property int count: 12
    readonly property real fade: 1 - Util.seg(t, 0.72, 1)
    reveal: Util.easeInOut(Util.seg(t, 0.55, 1))
    contentOpacity: Util.seg(t, 0.4, 0.8)

    function starAngle(i) { return 2 * Math.PI * i / count + (Util.hash(seed, i) - 0.5) * 0.3 }
    function starR(i) { return ringR * (0.9 + 0.2 * Util.hash(seed, i + 31)) }
    function sx(i) { return c + starR(i) * Math.sin(starAngle(i)) }
    function sy(i) { return c - starR(i) * Math.cos(starAngle(i)) }

    // links
    Repeater {
        model: a.count
        Rectangle {
            required property int index
            readonly property int next: (index + 1) % a.count
            readonly property real dx: a.sx(next) - a.sx(index)
            readonly property real dy: a.sy(next) - a.sy(index)
            readonly property real l: Util.easeOut(Util.seg(a.t, 0.1 + index * 0.03, 0.32 + index * 0.03))
            x: a.sx(index)
            y: a.sy(index) - height / 2
            width: Math.sqrt(dx * dx + dy * dy) * l
            height: Math.max(1, a.d * 0.008)
            transformOrigin: Item.Left
            rotation: Math.atan2(dy, dx) * 180 / Math.PI
            color: a.accent
            opacity: 0.6 * a.fade
        }
    }

    // stars
    Repeater {
        model: a.count
        Item {
            required property int index
            readonly property real u: Util.seg(a.t, index * 0.03, index * 0.03 + 0.16)
            x: a.sx(index)
            y: a.sy(index)
            opacity: a.fade
            Rectangle {
                width: a.d * 0.075 * parent.u
                height: width
                radius: width / 2
                x: -width / 2
                y: -height / 2
                color: a.accent
                opacity: 0.25
            }
            Rectangle {
                width: Math.max(2, a.d * 0.028) * Util.easeOutBack(parent.u)
                height: width
                radius: width / 2
                x: -width / 2
                y: -height / 2
                color: Qt.lighter(a.accent, 1.5)
            }
        }
    }
}
