import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2

// Two joined buttons: one duration, or a routine of steps.
RowLayout {
    id: kind
    property bool routine: false
    spacing: 0
    QQC2.Button {
        text: "One duration"
        icon.name: "chronometer"
        checkable: true
        checked: !kind.routine
        onClicked: kind.routine = false
    }
    QQC2.Button {
        text: "Routine"
        icon.name: "media-playlist-repeat"
        checkable: true
        checked: kind.routine
        onClicked: kind.routine = true
        QQC2.ToolTip.visible: hovered
        QQC2.ToolTip.delay: 400
        QQC2.ToolTip.text: "Steps in sequence, like breathing, stretching or Pomodoro"
    }
}
