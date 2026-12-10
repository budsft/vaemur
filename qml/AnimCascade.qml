import QtQuick
import org.kde.kirigami as Kirigami
import io.github.budsft.vaemur

// Digit Cascade: each digit rolls up like a slot reel and locks into
// place, left to right.
AnimBase {
    id: a
    duration: 1300
    readonly property string text: host ? host.timeText : ""
    readonly property real fs: host ? host.fontSize : 20
    reveal: Util.easeOut(Util.seg(t, 0, 0.7))
    contentOpacity: t > 0.985 ? 1 : 0

    Text {
        id: probe
        visible: false
        text: "0"
        font.pixelSize: a.fs
        font.weight: Font.Medium
        font.features: { "tnum": 1 }
    }
    Text {
        id: colonProbe
        visible: false
        text: ":"
        font: probe.font
    }

    Row {
        anchors.horizontalCenter: parent.horizontalCenter
        y: (a.host ? a.host.textCenterY : a.c) - probe.implicitHeight / 2

        Repeater {
            model: a.text.length
            Item {
                id: cell
                required property int index
                readonly property string ch: a.text.charAt(index)
                readonly property bool isDigit: ch >= "0" && ch <= "9"
                readonly property real u: Util.easeOutBack(Util.seg(a.t, index * 0.07, 0.62 + index * 0.07))
                width: isDigit ? probe.implicitWidth : colonProbe.implicitWidth
                height: probe.implicitHeight
                clip: true

                Text {
                    visible: !cell.isDigit
                    text: cell.ch
                    font: probe.font
                    color: Kirigami.Theme.textColor
                    opacity: Util.seg(a.t, 0.2, 0.6)
                }

                Column {
                    visible: cell.isDigit
                    y: -6 * cell.height * cell.u
                    Repeater {
                        model: 7
                        Text {
                            required property int index
                            height: cell.height
                            text: index === 6 ? cell.ch : String(Math.floor(Util.hash(a.seed + cell.index, index) * 10))
                            font: probe.font
                            color: Kirigami.Theme.textColor
                            opacity: index === 6 ? 1 : 0.55
                        }
                    }
                }
            }
        }
    }
}
