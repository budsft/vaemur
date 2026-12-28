import QtQuick
import org.kde.kirigami as Kirigami
import io.github.budsft.vaemur

// Two digits of a time to type over, scroll, drag up and down, or step
// with the arrow keys. A second digit moves on to the next cell.
Item {
    id: cell

    property int value: 0
    property int to: 59
    property string name
    /// Drawn back, like the hours of a timer that has none.
    property bool faint: false
    /// Only one digit wide (the hours, mostly).
    property bool narrow: false
    property real size: 38
    property color accent: Ui.accent
    /// The value → what the cell shows for it.
    property var label: Util.pad
    property Item next: null
    property Item previous: null
    signal moved(int value)

    /// The first digit typed, waiting for a second.
    property int typed: -1

    function step(by) {
        typed = -1
        moved((value + by + to + 1) % (to + 1))
    }
    function type(digit) {
        const second = typed >= 0
        const v = second ? typed * 10 + digit : digit
        typed = second ? -1 : digit
        moved(Math.min(to, v))
        if ((second || digit * 10 > to) && next)
            next.forceActiveFocus()
    }

    implicitWidth: narrow ? probe.advanceWidth / 2 + size * 0.18 : probe.advanceWidth + size * 0.14
    implicitHeight: Math.round(size * 1.24)
    activeFocusOnTab: true
    onActiveFocusChanged: typed = -1

    TextMetrics {
        id: probe
        text: "00"
        font: digits.font
    }
    Rectangle {
        anchors.fill: parent
        radius: cell.size * 0.18
        color: cell.activeFocus ? Qt.alpha(cell.accent, 0.2)
             : hover.hovered ? Qt.alpha(Kirigami.Theme.textColor, 0.06) : "transparent"
        Behavior on color { ColorAnimation { duration: 120 } }
    }
    Text {
        id: digits
        anchors.centerIn: parent
        text: cell.label(cell.value)
        color: Kirigami.Theme.textColor
        opacity: cell.faint && !cell.activeFocus ? 0.3 : 1
        font.pixelSize: cell.size
        font.features: { "tnum": 1 }
    }

    HoverHandler { id: hover; cursorShape: Qt.SizeVerCursor }
    TapHandler { onTapped: cell.forceActiveFocus() }
    WheelHandler {
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        property real turned: 0
        onWheel: event => {
            turned += event.angleDelta.y
            for (; Math.abs(turned) >= 120; turned -= Math.sign(turned) * 120)
                cell.step(Math.sign(turned))
        }
    }
    DragHandler {
        target: null
        xAxis.enabled: false
        property int from: 0
        onActiveChanged: if (active) from = cell.value
        onTranslationChanged: if (active) {
            const n = cell.to + 1
            cell.moved(((from - Math.round(translation.y / 9)) % n + n) % n)
        }
    }

    Keys.onPressed: event => {
        if (event.key === Qt.Key_Up)
            step(1)
        else if (event.key === Qt.Key_Down)
            step(-1)
        else if (event.key === Qt.Key_Right && next)
            next.forceActiveFocus()
        else if (event.key === Qt.Key_Left && previous)
            previous.forceActiveFocus()
        else if (event.key === Qt.Key_Backspace) {
            typed = -1
            moved(0)
        } else if (/^[0-9]$/.test(event.text))
            type(+event.text)
        else
            return
        event.accepted = true
    }
    Accessible.role: Accessible.SpinBox
    Accessible.name: name + ": " + label(value)
}
