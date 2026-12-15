import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami
import io.github.budsft.vaemur

// Create (row = -1) or edit a timer in the current group, in three tabs:
// the time (or a routine's steps), its look, and what happens when done.
EditorShell {
    id: page

    required property int row
    readonly property bool isNew: row < 0
    readonly property var tpl: Ui.group.template
    readonly property var existing: isNew ? null : JSON.parse(App.timerJson(App.currentGroup, row))

    title: isNew ? "New timer in " + Ui.group.name : "Edit timer"
    icon: Util.iconSource(Ui.group.icon)
    // The editor takes on the color being picked.
    accent: colorPick.value === "inherit" ? Ui.group.accent : Ui.accentColor(colorPick.value)
    tabs: [{ name: "Timer", icon: "chronometer" },
           { name: "Look", icon: "preferences-desktop-theme" },
           { name: "When done", icon: "preferences-desktop-notification-bell" }]

    function save(start) {
        const g = App.currentGroup
        const routineJson = kind.routine && routineLoader.item ? routineLoader.item.json() : ""
        let r = row
        const endsAt = kind.endsAt ? endTime.minute : -1
        // A routine or an end time is set before starting, since setting one
        // starts over.
        if (isNew)
            r = App.addCustomTimer(g, label.text, duration.valueMs, anim.value, repeat.checked, sound.checked,
                                   start && !routineJson && endsAt < 0)
        else
            App.editTimer(g, row, label.text, duration.valueMs, anim.value, repeat.checked, sound.checked)
        if (r >= 0) {
            App.setTimerRoutine(g, r, routineJson)
            App.setTimerEndsAt(g, r, endsAt)
            App.setTimerChime(g, r, chime.value)
            App.setTimerProgress(g, r, progressStyle.value)
            App.setTimerCard(g, r, cardLook.value)
            App.setTimerDigits(g, r, digits.value)
            App.setTimerColor(g, r, colorPick.value)
            App.setTimerColorParts(g, r, parts.value ? JSON.stringify(parts.value) : "")
            App.setTimerLight(g, r, ringLight.value)
            if (start && (routineJson || endsAt >= 0))
                App.toggle(g, r)
        }
        page.done()
    }

    Keys.onReturnPressed: save(isNew)
    Keys.onEnterPressed: save(isNew)

    // -- Timer -------------------------------------------------------------
    ColumnLayout {
        spacing: 14
        GridLayout {
            Layout.fillWidth: true
            columns: 2
            columnSpacing: 10
            rowSpacing: 10
            QQC2.Label { text: "Name:"; Layout.alignment: Qt.AlignRight }
            QQC2.TextField {
                id: label
                Layout.fillWidth: true
                placeholderText: page.tpl.label || "Timer"
                text: page.existing ? page.existing.label : (page.tpl.label || "")
                Component.onCompleted: forceActiveFocus()
            }
            QQC2.Label { text: "Kind:"; Layout.alignment: Qt.AlignRight }
            TimerKind {
                id: kind
                value: page.existing ? of(page.existing.routine, page.existing.endsAt)
                                     : of(page.tpl.routine, page.tpl.ends_at)
            }
        }
        DurationPicker {
            id: duration
            Layout.fillWidth: true
            visible: kind.value === "duration"
            initialMs: page.existing ? page.existing.durationMs : page.tpl.duration_ms
        }
        EndsAtPicker {
            id: endTime
            Layout.fillWidth: true
            visible: kind.endsAt
            initial: page.existing ? page.existing.endsAt : (page.tpl.ends_at ?? -1)
        }
        Loader {
            id: routineLoader
            Layout.fillWidth: true
            active: kind.routine
            visible: active
            sourceComponent: RoutineEditor {
                initial: page.existing ? page.existing.routine : page.tpl.routine
                saveName: label.text.trim() || label.placeholderText
                onPresetPicked: name => { if (!label.text.trim().length) label.text = name }
            }
        }
    }

    // -- Look --------------------------------------------------------------
    Kirigami.FormLayout {
        wideMode: true
        AccentPicker {
            id: colorPick
            Kirigami.FormData.label: "Color:"
            // Group, No color and six colors, then the other four.
            Layout.preferredWidth: 348
            allowInherit: true
            allowNone: true
            inheritColor: Ui.group.accent
            value: page.existing ? page.existing.color : "inherit"
            Layout.topMargin: 6
        }
        ColorPartsPicker {
            id: parts
            Kirigami.FormData.label: "Color on:"
            colorKey: colorPick.value === "inherit" ? Ui.group.accentKey : colorPick.value
            value: page.existing ? page.existing.colorParts : null
            groupParts: Ui.group.colorParts
            look: Util.resolveCard(cardLook.value, "inherit", cardLook.inheritsFrom, cardLook.shuffle)
        }
        // The color stands apart from the styles below it.
        Kirigami.Separator {
            Kirigami.FormData.isSection: true
        }
        AnimationPicker {
            id: anim
            Kirigami.FormData.label: "Start animation:"
            Layout.fillWidth: true
            value: page.existing ? page.existing.animation : "inherit"
            inheritsFrom: page.tpl.animation !== "inherit" ? page.tpl.animation : Ui.settings.animation
            accent: parts.ringColor
        }
        ProgressPicker {
            id: progressStyle
            Kirigami.FormData.label: "Progress style:"
            Layout.fillWidth: true
            value: page.existing ? page.existing.progress : (page.tpl.progress || "inherit")
            inheritsFrom: page.tpl.progress && page.tpl.progress !== "inherit" ? page.tpl.progress : Ui.settings.progress
            accent: parts.ringColor
        }
        LightPicker {
            id: ringLight
            Kirigami.FormData.label: "Ring light:"
            Layout.fillWidth: true
            value: page.existing ? page.existing.light : (page.tpl.light || "inherit")
            inheritsFrom: page.tpl.light && page.tpl.light !== "inherit" ? page.tpl.light : Ui.settings.ring_light
            accent: parts.ringColor
        }
        CardPicker {
            id: cardLook
            Kirigami.FormData.label: "Card look:"
            Layout.fillWidth: true
            value: page.existing ? page.existing.card : (page.tpl.card || "inherit")
            inheritsFrom: page.tpl.card && page.tpl.card !== "inherit" ? page.tpl.card : Ui.settings.card_look
            accent: parts.lookColor
        }
        DigitPicker {
            id: digits
            Kirigami.FormData.label: "Digit motion:"
            Layout.fillWidth: true
            value: page.existing ? page.existing.digits : (page.tpl.digits || "inherit")
            inheritsFrom: page.tpl.digits && page.tpl.digits !== "inherit" ? page.tpl.digits : Ui.settings.digits
            accent: parts.ringColor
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

    buttons: [
        QQC2.Button {
            visible: !page.isNew
            text: "Delete"
            icon.name: "edit-delete"
            onClicked: {
                App.removeTimer(App.currentGroup, page.row)
                page.done()
            }
        },
        Item { Layout.fillWidth: true },
        QQC2.Button { text: "Cancel"; onClicked: page.done() },
        QQC2.Button {
            text: page.isNew ? "Add" : "Save"
            icon.name: page.isNew ? "list-add" : "document-save"
            onClicked: page.save(false)
        },
        QQC2.Button {
            visible: page.isNew
            text: "Add & start"
            icon.name: "media-playback-start"
            highlighted: true
            onClicked: page.save(true)
        }
    ]
}
