import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami
import io.github.budsft.vaemur

// Create (row = -1) or edit a timer in the current group.
ColumnLayout {
    id: page

    required property int row
    readonly property bool isNew: row < 0
    readonly property var tpl: Ui.group.template
    readonly property var existing: isNew ? null : JSON.parse(App.timerJson(App.currentGroup, row))

    signal done()
    implicitWidth: 420
    spacing: 10

    function save(start) {
        const g = App.currentGroup
        const routineJson = routineSwitch.checked ? routineLoader.item.json() : ""
        let r = row
        // A routine is set before starting, since setting one starts over.
        if (isNew)
            r = App.addCustomTimer(g, label.text, duration.valueMs, anim.value, repeat.checked, sound.checked,
                                   start && !routineJson)
        else
            App.editTimer(g, row, label.text, duration.valueMs, anim.value, repeat.checked, sound.checked)
        if (r >= 0) {
            App.setTimerRoutine(g, r, routineJson)
            App.setTimerChime(g, r, chime.value)
            App.setTimerProgress(g, r, progressStyle.value)
            App.setTimerCard(g, r, cardLook.value)
            if (start && routineJson)
                App.toggle(g, r)
        }
        page.done()
    }

    Keys.onReturnPressed: save(isNew)
    Keys.onEnterPressed: save(isNew)

    SheetHeader {
        title: page.isNew ? "New timer in " + Ui.group.name : "Edit timer"
        icon: Util.iconSource(Ui.group.icon)
    }

    Kirigami.FormLayout {
        Layout.fillWidth: true

        QQC2.TextField {
            id: label
            Kirigami.FormData.label: "Name:"
            placeholderText: page.tpl.label || "Timer"
            text: page.existing ? page.existing.label : (page.tpl.label || "")
            Component.onCompleted: forceActiveFocus()
        }
        QQC2.Switch {
            id: routineSwitch
            Kirigami.FormData.label: "Routine:"
            text: "Play steps in sequence"
            checked: page.existing ? !!page.existing.routine : !!page.tpl.routine
        }
        DurationPicker {
            id: duration
            visible: !routineSwitch.checked
            Kirigami.FormData.label: "Duration:"
            initialMs: page.existing ? page.existing.durationMs : page.tpl.duration_ms
        }
        Loader {
            id: routineLoader
            Kirigami.FormData.label: "Steps:"
            Layout.fillWidth: true
            Layout.preferredWidth: 360
            active: routineSwitch.checked
            visible: active
            sourceComponent: RoutineEditor {
                initial: page.existing ? page.existing.routine : page.tpl.routine
                onPresetPicked: name => { if (!label.text.trim().length) label.text = name }
            }
        }
        AnimationPicker {
            id: anim
            Kirigami.FormData.label: "Start animation:"
            Layout.fillWidth: true
            value: page.existing ? page.existing.animation : "inherit"
            inheritsFrom: page.tpl.animation !== "inherit" ? page.tpl.animation : Ui.settings.animation
        }
        ProgressPicker {
            id: progressStyle
            Kirigami.FormData.label: "Progress style:"
            Layout.fillWidth: true
            value: page.existing ? page.existing.progress : (page.tpl.progress || "inherit")
            inheritsFrom: page.tpl.progress && page.tpl.progress !== "inherit" ? page.tpl.progress : Ui.settings.progress
        }
        CardPicker {
            id: cardLook
            Kirigami.FormData.label: "Card look:"
            Layout.fillWidth: true
            value: page.existing ? page.existing.card : (page.tpl.card || "inherit")
            inheritsFrom: page.tpl.card && page.tpl.card !== "inherit" ? page.tpl.card : Ui.settings.card_look
        }
        QQC2.Switch {
            id: repeat
            Kirigami.FormData.label: "Repeat:"
            enabled: !routineSwitch.checked
            text: routineSwitch.checked ? "Set by the routine's rounds" : "Start again when done"
            checked: page.existing ? page.existing.repeat : page.tpl.repeat
        }
        QQC2.Switch {
            id: sound
            Kirigami.FormData.label: "Sound:"
            text: "Chime when done"
            checked: page.existing ? page.existing.sound : page.tpl.sound
        }
        ChimePicker {
            id: chime
            Kirigami.FormData.label: "Chime:"
            Layout.fillWidth: true
            enabled: sound.checked
            value: page.existing ? page.existing.chime : (page.tpl.chime || "inherit")
            inheritsFrom: page.tpl.chime && page.tpl.chime !== "inherit" ? page.tpl.chime : Ui.settings.chime
        }
    }

    RowLayout {
        Layout.fillWidth: true
        Layout.topMargin: 6
        QQC2.Button {
            visible: !page.isNew
            text: "Delete"
            icon.name: "edit-delete"
            onClicked: {
                App.removeTimer(App.currentGroup, page.row)
                page.done()
            }
        }
        Item { Layout.fillWidth: true }
        QQC2.Button { text: "Cancel"; onClicked: page.done() }
        QQC2.Button {
            text: page.isNew ? "Add" : "Save"
            icon.name: page.isNew ? "list-add" : "document-save"
            onClicked: page.save(false)
        }
        QQC2.Button {
            visible: page.isNew
            text: "Add & start"
            icon.name: "media-playback-start"
            highlighted: true
            onClicked: page.save(true)
        }
    }
}
