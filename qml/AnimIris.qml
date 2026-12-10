import QtQuick
import QtQuick.Shapes
import io.github.budsft.vaemur

// Iris: six aperture blades rotate open to reveal the time.
AnimBase {
    id: a
    duration: 1250
    readonly property real open: Util.easeInOut(Util.seg(t, 0.12, 0.88))
    contentOpacity: Util.seg(t, 0.3, 0.75)
    contentScale: 0.94 + 0.06 * open
    opacity: Util.seg(t, 0, 0.06)

    Repeater {
        model: 6
        Item {
            id: blade
            required property int index
            readonly property real mid: index * Math.PI / 3
            width: a.d
            height: a.d
            opacity: 1 - Util.seg(a.open, 0.55, 1)
            transform: [
                Rotation { origin.x: a.c; origin.y: a.c; angle: 46 * a.open },
                Translate {
                    x: Math.sin(blade.mid) * a.d * (0.008 + 0.22 * a.open)
                    y: -Math.cos(blade.mid) * a.d * (0.008 + 0.22 * a.open)
                }
            ]

            Shape {
                id: sh
                anchors.fill: parent
                preferredRendererType: Shape.CurveRenderer
                readonly property real r: a.ringR + a.thickness / 2
                readonly property real a0: blade.mid - Math.PI / 6
                readonly property real a1: blade.mid + Math.PI / 6
                ShapePath {
                    fillColor: Qt.lighter(a.accent, blade.index % 2 ? 1.0 : 1.14)
                    strokeColor: "transparent"
                    strokeWidth: 0
                    startX: a.c
                    startY: a.c
                    PathLine { x: a.c + sh.r * Math.sin(sh.a0); y: a.c - sh.r * Math.cos(sh.a0) }
                    PathArc {
                        x: a.c + sh.r * Math.sin(sh.a1)
                        y: a.c - sh.r * Math.cos(sh.a1)
                        radiusX: sh.r
                        radiusY: sh.r
                    }
                    PathLine { x: a.c; y: a.c }
                }
            }
        }
    }
}
