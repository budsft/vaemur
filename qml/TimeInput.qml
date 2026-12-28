import QtQuick
import org.kde.kirigami as Kirigami
import io.github.budsft.vaemur

// The draft's time as digits to edit in place: hours, minutes and seconds,
// or a time of day.
Row {
    id: input

    required property TimerDraft draft
    property real size: 38
    readonly property bool clock: draft.kind === "endsAt"
    readonly property int total: Math.round(draft.ms / 1000)
    readonly property int hours: Math.floor(total / 3600)
    readonly property int minutes: Math.floor(total % 3600 / 60)
    readonly property int seconds: total % 60

    function put(h, m, s) {
        draft.ms = Math.max(1, (h * 60 + m) * 60 + s) * 1000
    }

    component Colon: Text {
        text: ":"
        color: Kirigami.Theme.textColor
        opacity: 0.45
        font.pixelSize: input.size * 0.85
        height: input.size * 1.18
        verticalAlignment: Text.AlignVCenter
    }

    DigitCell {
        id: hoursCell
        visible: !input.clock
        name: "Hours"
        size: input.size
        accent: input.draft.accent
        to: 99
        value: input.hours
        label: v => v
        narrow: input.hours < 10
        faint: input.hours === 0
        next: minutesCell
        onMoved: v => input.put(v, input.minutes, input.seconds)
    }
    Colon { visible: !input.clock; opacity: input.hours ? 0.45 : 0.25 }
    DigitCell {
        id: minutesCell
        visible: !input.clock
        name: "Minutes"
        size: input.size
        accent: input.draft.accent
        value: input.minutes
        faint: input.total < 60
        previous: hoursCell
        next: secondsCell
        onMoved: v => input.put(input.hours, v, input.seconds)
    }
    Colon { visible: !input.clock }
    DigitCell {
        id: secondsCell
        visible: !input.clock
        name: "Seconds"
        size: input.size
        accent: input.draft.accent
        value: input.seconds
        previous: minutesCell
        onMoved: v => input.put(input.hours, input.minutes, v)
    }

    DigitCell {
        id: hourCell
        visible: input.clock
        name: "Hour"
        size: input.size
        accent: input.draft.accent
        to: 23
        value: Math.floor(input.draft.minute / 60)
        label: v => Util.clock12h ? (v + 11) % 12 + 1 : Util.pad(v)
        narrow: Util.clock12h && (value + 11) % 12 < 9
        next: minuteCell
        onMoved: v => input.draft.minute = v * 60 + input.draft.minute % 60
    }
    Colon { visible: input.clock }
    DigitCell {
        id: minuteCell
        visible: input.clock
        name: "Minute"
        size: input.size
        accent: input.draft.accent
        value: input.draft.minute % 60
        previous: hourCell
        onMoved: v => input.draft.minute = Math.floor(input.draft.minute / 60) * 60 + v
    }
    // AM or PM: a click flips it.
    Item {
        visible: input.clock && Util.clock12h
        width: half.implicitWidth + 8
        height: hourCell.implicitHeight
        Text {
            id: half
            x: 6
            anchors.baseline: parent.bottom
            anchors.baselineOffset: -input.size * 0.3
            text: input.draft.minute < 720 ? Qt.locale().amText : Qt.locale().pmText
            color: Kirigami.Theme.textColor
            opacity: halfHover.hovered ? 1 : 0.65
            font.pixelSize: 14
            font.weight: Font.Medium
        }
        HoverHandler { id: halfHover; cursorShape: Qt.PointingHandCursor }
        TapHandler { onTapped: input.draft.minute = (input.draft.minute + 720) % 1440 }
        Accessible.role: Accessible.Button
        Accessible.name: half.text
    }
}
