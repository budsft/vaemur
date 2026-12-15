import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami
import io.github.budsft.vaemur

// Create (groupIndex = -1) or edit a group: name, icon and color. Its timer
// template has its own page (TemplateEditor.qml).
ColumnLayout {
    id: page

    required property int groupIndex
    readonly property bool isNew: groupIndex < 0
    readonly property var g: isNew ? null : (Ui.groups[groupIndex] || null)

    signal done()
    implicitWidth: 420
    spacing: 10

    function save() {
        const n = name.text.trim() || "Timers"
        let index = page.groupIndex
        if (page.isNew)
            index = App.addGroup(n, icons.value, accents.value)
        else
            App.editGroup(index, n, icons.value, accents.value)
        App.setGroupColorParts(index, ringPart.checked, buttonPart.checked, cardPart.checked)
        if (page.isNew)
            App.currentGroup = index
        page.done()
    }

    SheetHeader {
        title: page.isNew ? "New group" : "Edit group"
        icon: Util.iconSource(icons.value)
        accent: Ui.accentColor(accents.value)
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
            accent: Ui.accentColor(accents.value)
        }
        AccentPicker {
            id: accents
            Kirigami.FormData.label: "Color:"
            Layout.preferredWidth: 6 * 36
            allowNone: true
            value: page.g ? page.g.accentKey : "none"
        }
        RowLayout {
            id: parts
            readonly property bool colored: accents.value !== "none"
            readonly property var initial: page.g ? page.g.colorParts : { ring: true, button: true, card: true }
            Kirigami.FormData.label: "Color on:"
            spacing: 18
            ColumnLayout {
                spacing: 2
                enabled: parts.colored
                QQC2.CheckBox { id: ringPart; text: "Ring"; checked: parts.initial.ring }
                QQC2.CheckBox { id: buttonPart; text: "Button"; checked: parts.initial.button }
                QQC2.CheckBox { id: cardPart; text: "Card look"; checked: parts.initial.card }
            }
            // How a timer in the group will look.
            CardSample {
                readonly property string resolved: Util.resolveCard("inherit", page.g ? page.g.template.card : "inherit",
                                                                    Ui.settings.card_look, 0)
                Layout.preferredWidth: 92
                Layout.preferredHeight: 108
                // A plain card has nothing to color; Glass shows the choice.
                look: resolved === "plain" && parts.colored && cardPart.checked ? "glass" : resolved
                ringColor: Ui.accentColor(ringPart.checked ? accents.value : "none")
                buttonColor: Ui.accentColor(buttonPart.checked ? accents.value : "none")
                lookColor: cardPart.checked && parts.colored ? Ui.accentColor(accents.value) : Ui.neutralLook
            }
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
