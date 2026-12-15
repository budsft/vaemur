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
        App.setGroupColorParts(index, parts.shown.ring, parts.shown.button, parts.shown.card)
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
        ColorPartsPicker {
            id: parts
            Kirigami.FormData.label: "Color on:"
            colorKey: accents.value
            value: page.g ? page.g.colorParts : { ring: true, button: true, card: true }
            // How a timer in the group will look.
            look: Util.resolveCard("inherit", page.g ? page.g.template.card : "inherit", Ui.settings.card_look, 0)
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
