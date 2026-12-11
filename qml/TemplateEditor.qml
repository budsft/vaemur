import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami
import io.github.budsft.vaemur

// A group's timer template: what new timers in the group start from.
ColumnLayout {
    id: page

    required property int groupIndex
    readonly property var g: Ui.groups[groupIndex] || Ui.fallbackGroup
    readonly property var tpl: g.template

    signal done()
    implicitWidth: 440
    spacing: 10

    function save(addTimer) {
        App.setTemplate(page.groupIndex, label.text, duration.valueMs, anim.value,
                        repeat.checked, sound.checked, auto.checked)
        App.setTemplateChime(page.groupIndex, chime.value)
        App.setTemplateProgress(page.groupIndex, progressStyle.value)
        App.setTemplateCard(page.groupIndex, cardLook.value)
        App.setTemplateRoutine(page.groupIndex, routineSwitch.checked ? routineLoader.item.json() : "")
        if (addTimer) {
            App.currentGroup = page.groupIndex
            App.addTimer(page.groupIndex)
        }
        page.done()
    }

    Keys.onReturnPressed: save(false)
    Keys.onEnterPressed: save(false)

    SheetHeader {
        title: "Timer template · " + page.g.name
        icon: Util.iconSource(page.g.icon)
        accent: page.g.accent
    }

    QQC2.Label {
        Layout.fillWidth: true
        Layout.bottomMargin: 4
        wrapMode: Text.Wrap
        opacity: 0.7
        text: "New timers in " + page.g.name + " start from this, and the N key adds one straight away."
    }

    Kirigami.FormLayout {
        Layout.fillWidth: true

        QQC2.TextField {
            id: label
            Kirigami.FormData.label: "Timer name:"
            placeholderText: "Timer"
            text: page.tpl.label
            Component.onCompleted: forceActiveFocus()
        }
        QQC2.Switch {
            id: routineSwitch
            Kirigami.FormData.label: "Routine:"
            text: "New timers play steps in sequence"
            checked: !!page.tpl.routine
        }
        DurationPicker {
            id: duration
            visible: !routineSwitch.checked
            Kirigami.FormData.label: "Duration:"
            initialMs: page.tpl.duration_ms
        }
        Loader {
            id: routineLoader
            Kirigami.FormData.label: "Steps:"
            Layout.fillWidth: true
            Layout.preferredWidth: 360
            active: routineSwitch.checked
            visible: active
            sourceComponent: RoutineEditor {
                initial: page.tpl.routine
                onPresetPicked: name => { if (!label.text.trim().length) label.text = name }
            }
        }
        AnimationPicker {
            id: anim
            Kirigami.FormData.label: "Start animation:"
            Layout.fillWidth: true
            value: page.tpl.animation
            inheritsFrom: Ui.settings.animation
        }
        ProgressPicker {
            id: progressStyle
            Kirigami.FormData.label: "Progress style:"
            Layout.fillWidth: true
            value: page.tpl.progress || "inherit"
        }
        CardPicker {
            id: cardLook
            Kirigami.FormData.label: "Card look:"
            Layout.fillWidth: true
            value: page.tpl.card || "inherit"
        }
        QQC2.Switch {
            id: auto
            Kirigami.FormData.label: "Behavior:"
            text: "Start right away"
            checked: page.tpl.auto_start
        }
        QQC2.Switch {
            id: repeat
            text: "Repeat when done"
            checked: page.tpl.repeat
        }
        QQC2.Switch {
            id: sound
            text: "Chime when done"
            checked: page.tpl.sound
        }
        ChimePicker {
            id: chime
            Kirigami.FormData.label: "Chime:"
            Layout.fillWidth: true
            enabled: sound.checked
            value: page.tpl.chime || "inherit"
        }
    }

    RowLayout {
        Layout.fillWidth: true
        Layout.topMargin: 6
        Item { Layout.fillWidth: true }
        QQC2.Button { text: "Cancel"; onClicked: page.done() }
        QQC2.Button {
            text: "Save & add timer"
            icon.name: "list-add"
            onClicked: page.save(true)
        }
        QQC2.Button {
            text: "Save"
            icon.name: "dialog-ok-apply"
            highlighted: true
            onClicked: page.save(false)
        }
    }
}
