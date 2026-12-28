import QtQuick
import org.kde.kirigami as Kirigami
import io.github.budsft.vaemur

// The timer's color on one line of dots: the group's (a ring around a dot),
// none (a slash), or one of its own.
Row {
    id: colors

    required property TimerDraft draft
    readonly property real dot: 20
    readonly property var choices: ["inherit", "none"].concat(Util.accents)
    spacing: (width - choices.length * dot) / (choices.length - 1)

    Repeater {
        model: colors.choices
        Rectangle {
            id: choice
            required property string modelData
            readonly property bool inherit: modelData === "inherit"
            readonly property bool none: modelData === "none"
            readonly property bool chosen: colors.draft.color.toLowerCase() === modelData
            readonly property color shown: inherit ? colors.draft.group.accent : Ui.accentColor(modelData)
            width: colors.dot
            height: colors.dot
            radius: colors.dot / 2
            color: inherit ? "transparent" : shown
            border.width: inherit ? 2 : 0
            border.color: shown
            scale: hover.hovered && !chosen ? 1.14 : 1
            Behavior on scale { NumberAnimation { duration: 100 } }
            Rectangle {
                visible: choice.inherit
                anchors.centerIn: parent
                width: 9
                height: 9
                radius: 4.5
                color: choice.shown
            }
            Rectangle {
                visible: choice.none
                anchors.centerIn: parent
                width: 2
                height: 12
                radius: 1
                rotation: 45
                color: Util.ink(choice.shown)
                opacity: 0.6
            }
            Rectangle {
                visible: choice.chosen
                anchors.centerIn: parent
                width: parent.width + 8
                height: width
                radius: width / 2
                color: "transparent"
                border.width: 1.5
                border.color: Kirigami.Theme.textColor
                opacity: 0.8
            }
            HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
            TapHandler { onTapped: colors.draft.color = choice.modelData }
            Tip {
                shown: hover.hovered
                text: choice.inherit ? "The group's color" : choice.none ? "No color: plain gray, in step with the theme" : ""
            }
            Accessible.role: Accessible.RadioButton
            Accessible.name: inherit ? "Group color" : none ? "No color" : modelData
            Accessible.checked: chosen
        }
    }
}
