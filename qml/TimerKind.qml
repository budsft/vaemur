import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2

// Three joined buttons: one duration, a time of day to end at, or a routine
// of steps.
RowLayout {
    id: kind
    /// "duration", "endsAt" or "routine".
    property string value: "duration"
    readonly property bool routine: value === "routine"
    readonly property bool endsAt: value === "endsAt"
    spacing: 0

    /// The kind of a timer or template with this routine and end time (-1 or
    /// nothing for none).
    function of(routine, endsAt) {
        return routine ? "routine" : endsAt >= 0 ? "endsAt" : "duration"
    }

    Repeater {
        model: [
            { key: "duration", name: "Duration", icon: "chronometer", hint: "Counts down for a set time" },
            { key: "endsAt", name: "Ends at", icon: "clock", hint: "Counts down to a time of day, like 5:30 PM" },
            { key: "routine", name: "Routine", icon: "media-playlist-repeat",
              hint: "Steps in sequence, like breathing, stretching or Pomodoro" }
        ]
        QQC2.Button {
            required property var modelData
            text: modelData.name
            icon.name: modelData.icon
            checkable: true
            checked: kind.value === modelData.key
            onClicked: {
                kind.value = modelData.key
                checked = Qt.binding(() => kind.value === modelData.key)
            }
            QQC2.ToolTip.visible: hovered
            QQC2.ToolTip.delay: 400
            QQC2.ToolTip.text: modelData.hint
        }
    }
}
