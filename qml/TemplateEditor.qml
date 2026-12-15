import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami
import io.github.budsft.vaemur

// A group's timer template: what new timers in the group start from.
EditorShell {
    id: page

    required property int groupIndex
    readonly property var g: Ui.groups[groupIndex] || Ui.fallbackGroup
    readonly property var tpl: g.template

    title: "Timer template · " + g.name
    icon: Util.iconSource(g.icon)
    accent: g.accent
    intro: "New timers in " + g.name + " start from this, and the N key adds one straight away."
    tabs: [{ name: "Timer", icon: "chronometer" },
           { name: "Look", icon: "preferences-desktop-theme" },
           { name: "When done", icon: "preferences-desktop-notification-bell" }]

    function save(addTimer) {
        App.setTemplate(page.groupIndex, label.text, duration.valueMs, anim.value,
                        repeat.checked, sound.checked, auto.checked)
        App.setTemplateChime(page.groupIndex, chime.value)
        App.setTemplateProgress(page.groupIndex, progressStyle.value)
        App.setTemplateCard(page.groupIndex, cardLook.value)
        App.setTemplateDigits(page.groupIndex, digits.value)
        App.setTemplateLight(page.groupIndex, ringLight.value)
        App.setTemplateRoutine(page.groupIndex,
                               kind.routine && routineLoader.item ? routineLoader.item.json() : "")
        App.setTemplateEndsAt(page.groupIndex, kind.endsAt ? endTime.minute : -1)
        if (addTimer) {
            App.currentGroup = page.groupIndex
            App.addTimer(page.groupIndex)
        }
        page.done()
    }

    Keys.onReturnPressed: save(false)
    Keys.onEnterPressed: save(false)

    // -- Timer -------------------------------------------------------------
    ColumnLayout {
        spacing: 14
        GridLayout {
            Layout.fillWidth: true
            columns: 2
            columnSpacing: 10
            rowSpacing: 10
            QQC2.Label { text: "Timer name:"; Layout.alignment: Qt.AlignRight }
            QQC2.TextField {
                id: label
                Layout.fillWidth: true
                placeholderText: "Timer"
                text: page.tpl.label
                Component.onCompleted: forceActiveFocus()
            }
            QQC2.Label { text: "Kind:"; Layout.alignment: Qt.AlignRight }
            TimerKind {
                id: kind
                value: of(page.tpl.routine, page.tpl.ends_at)
            }
            QQC2.Label { text: "Start:"; Layout.alignment: Qt.AlignRight }
            QQC2.Switch {
                id: auto
                text: "Right away when added"
                checked: page.tpl.auto_start
            }
        }
        DurationPicker {
            id: duration
            Layout.fillWidth: true
            visible: kind.value === "duration"
            initialMs: page.tpl.duration_ms
        }
        EndsAtPicker {
            id: endTime
            Layout.fillWidth: true
            visible: kind.endsAt
            initial: page.tpl.ends_at ?? -1
        }
        Loader {
            id: routineLoader
            Layout.fillWidth: true
            active: kind.routine
            visible: active
            sourceComponent: RoutineEditor {
                initial: page.tpl.routine
                saveName: label.text.trim() || page.g.name
                onPresetPicked: name => { if (!label.text.trim().length) label.text = name }
            }
        }
    }

    // -- Look --------------------------------------------------------------
    Kirigami.FormLayout {
        wideMode: true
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
        LightPicker {
            id: ringLight
            Kirigami.FormData.label: "Ring light:"
            Layout.fillWidth: true
            value: page.tpl.light || "inherit"
        }
        CardPicker {
            id: cardLook
            Kirigami.FormData.label: "Card look:"
            Layout.fillWidth: true
            value: page.tpl.card || "inherit"
        }
        DigitPicker {
            id: digits
            Kirigami.FormData.label: "Digit motion:"
            Layout.fillWidth: true
            value: page.tpl.digits || "inherit"
        }
    }

    // -- When done ---------------------------------------------------------
    Kirigami.FormLayout {
        wideMode: true
        QQC2.Switch {
            id: repeat
            Kirigami.FormData.label: "Repeat:"
            enabled: !kind.routine
            text: kind.routine ? "Set by the routine's rounds" : kind.endsAt ? "Every day at this time" : "Start again when done"
            checked: page.tpl.repeat
        }
        QQC2.Switch {
            id: sound
            Kirigami.FormData.label: "Sound:"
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

    buttons: [
        Item { Layout.fillWidth: true },
        QQC2.Button { text: "Cancel"; onClicked: page.done() },
        QQC2.Button {
            text: "Save & add timer"
            icon.name: "list-add"
            onClicked: page.save(true)
        },
        QQC2.Button {
            text: "Save"
            icon.name: "dialog-ok-apply"
            highlighted: true
            onClicked: page.save(false)
        }
    ]
}
