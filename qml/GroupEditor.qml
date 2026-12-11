import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami
import io.github.budsft.vaemur

// Create (groupIndex = -1) or edit a group and its timer template.
ColumnLayout {
    id: page

    required property int groupIndex
    readonly property bool isNew: groupIndex < 0
    readonly property var g: isNew ? null : (Ui.groups[groupIndex] || null)
    readonly property var tpl: g ? g.template : Ui.fallbackGroup.template

    signal done()
    implicitWidth: 460
    spacing: 10

    function save() {
        const n = name.text.trim() || "Timers"
        let index = page.groupIndex
        if (page.isNew)
            index = App.addGroup(n, icons.value, accents.value)
        else
            App.editGroup(index, n, icons.value, accents.value)
        App.setTemplate(index, tplLabel.text, tplDuration.valueMs, tplAnim.value,
                        tplRepeat.checked, tplSound.checked, tplAuto.checked)
        App.setTemplateChime(index, tplChime.value)
        if (page.isNew)
            App.currentGroup = index
        page.done()
    }

    SheetHeader {
        title: page.isNew ? "New group" : "Edit group"
        icon: Util.iconSource(icons.value)
        accent: accents.value
    }

    Kirigami.FormLayout {
        Layout.fillWidth: true

        QQC2.TextField {
            id: name
            Kirigami.FormData.label: "Name:"
            placeholderText: "Cooking, Study, Work…"
            text: page.g ? page.g.name : ""
            Component.onCompleted: forceActiveFocus()
            onAccepted: page.save()
        }
        IconPicker {
            id: icons
            Kirigami.FormData.label: "Icon:"
            Layout.preferredWidth: 6 * 46
            value: page.g ? page.g.icon : "general"
            accent: accents.value
        }
        AccentPicker {
            id: accents
            Kirigami.FormData.label: "Color:"
            Layout.preferredWidth: 6 * 36
            value: page.g ? page.g.accent : Util.accents[Ui.groups.length % Util.accents.length]
        }

        Kirigami.Separator {
            Kirigami.FormData.isSection: true
            Kirigami.FormData.label: "Timer template"
        }
        QQC2.Label {
            Layout.maximumWidth: 280
            wrapMode: Text.Wrap
            opacity: 0.7
            text: "The + button adds timers like this."
        }
        QQC2.TextField {
            id: tplLabel
            Kirigami.FormData.label: "Timer name:"
            placeholderText: "Timer"
            text: page.tpl.label
        }
        DurationPicker {
            id: tplDuration
            Kirigami.FormData.label: "Duration:"
            initialMs: page.tpl.duration_ms
        }
        AnimationPicker {
            id: tplAnim
            Kirigami.FormData.label: "Start animation:"
            Layout.fillWidth: true
            value: page.tpl.animation
            inheritsFrom: Ui.settings.animation
        }
        QQC2.Switch {
            id: tplAuto
            Kirigami.FormData.label: "Behavior:"
            text: "Start right away"
            checked: page.tpl.auto_start
        }
        QQC2.Switch {
            id: tplRepeat
            text: "Repeat when done"
            checked: page.tpl.repeat
        }
        QQC2.Switch {
            id: tplSound
            text: "Chime when done"
            checked: page.tpl.sound
        }
        ChimePicker {
            id: tplChime
            Kirigami.FormData.label: "Chime:"
            Layout.fillWidth: true
            enabled: tplSound.checked
            value: page.tpl.chime || "inherit"
        }
    }

    RowLayout {
        Layout.fillWidth: true
        Layout.topMargin: 6
        QQC2.Button {
            visible: !page.isNew && Ui.groups.length > 1
            text: "Delete group…"
            icon.name: "edit-delete"
            onClicked: {
                const index = page.groupIndex
                page.done()
                if (page.g && page.g.count > 0)
                    Ui.confirmDeleteGroup(index)
                else
                    App.removeGroup(index)
            }
        }
        Item { Layout.fillWidth: true }
        QQC2.Button { text: "Cancel"; onClicked: page.done() }
        QQC2.Button {
            text: page.isNew ? "Create" : "Save"
            icon.name: "dialog-ok-apply"
            highlighted: true
            onClicked: page.save()
        }
    }
}
