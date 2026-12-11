import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami
import io.github.budsft.vaemur

// Settings › Routines: the saved routines offered as presets in the timer
// and template editors. Each opens in place for editing; changes are kept
// when Save is pressed.
Column {
    id: list

    readonly property var routines: Ui.settings.routines
    /// The routine open for editing: an index, -1 for none, or
    /// routines.length for a new one.
    property int editing: -1

    spacing: 6

    function store(arr) {
        Ui.setSetting("routines", JSON.stringify(arr))
    }
    function put(index, entry) {
        const arr = routines.slice()
        if (index >= arr.length)
            arr.push(entry)
        else
            arr[index] = entry
        store(arr)
        editing = -1
    }
    function remove(index) {
        const arr = routines.slice()
        arr.splice(index, 1)
        store(arr)
        editing = -1
    }
    function move(from, to) {
        const arr = routines.slice()
        arr.splice(to, 0, arr.splice(from, 1)[0])
        store(arr)
    }

    QQC2.Label {
        width: parent.width
        wrapMode: Text.Wrap
        opacity: 0.7
        text: "Routines play steps in order, like breathing, stretching or Pomodoro. These are the ones offered when a timer or a group's template is set to a routine; an editor can also save its steps here."
    }

    Item { width: 1; height: 4 }

    Repeater {
        model: list.routines.length + 1
        delegate: Loader {
            id: slot
            required property int index
            readonly property bool isNew: index === list.routines.length
            width: list.width
            // The extra slot at the end is only there while adding one.
            active: !isNew || list.editing === index
            visible: active
            sourceComponent: list.editing === index ? editorCard : rowCard

            Component {
                id: rowCard
                Rectangle {
                    id: rowItem
                    readonly property var r: list.routines[slot.index] || ({ name: "", steps: [] })
                    height: 54
                    radius: 10
                    color: hover.hovered ? Qt.alpha(Kirigami.Theme.textColor, 0.07)
                                         : Qt.alpha(Kirigami.Theme.textColor, 0.035)
                    border.width: 1
                    border.color: Qt.alpha(Kirigami.Theme.textColor, 0.08)

                    HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
                    TapHandler { onTapped: list.editing = slot.index }

                    Column {
                        anchors.left: parent.left
                        anchors.leftMargin: 14
                        anchors.right: rowButtons.left
                        anchors.rightMargin: 8
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 2
                        QQC2.Label {
                            width: parent.width
                            text: rowItem.r.name
                            font.weight: Font.DemiBold
                            elide: Text.ElideRight
                        }
                        QQC2.Label {
                            width: parent.width
                            opacity: 0.65
                            font.pointSize: Kirigami.Theme.smallFont.pointSize
                            elide: Text.ElideRight
                            text: Util.routineSummary(rowItem.r)
                                  + (rowItem.r.hint ? " — " + rowItem.r.hint : "")
                        }
                    }
                    Row {
                        id: rowButtons
                        anchors.right: parent.right
                        anchors.rightMargin: 8
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 2
                        IconButton {
                            size: 28
                            icon: "go-up"
                            tip: "Move up"
                            enabled: slot.index > 0
                            opacity: enabled ? 1 : 0.3
                            onClicked: list.move(slot.index, slot.index - 1)
                        }
                        IconButton {
                            size: 28
                            icon: "go-down"
                            tip: "Move down"
                            enabled: slot.index < list.routines.length - 1
                            opacity: enabled ? 1 : 0.3
                            onClicked: list.move(slot.index, slot.index + 1)
                        }
                        IconButton {
                            size: 28
                            icon: "document-edit"
                            tip: "Edit"
                            onClicked: list.editing = slot.index
                        }
                    }
                }
            }

            Component {
                id: editorCard
                Rectangle {
                    id: card
                    readonly property var r: slot.isNew ? null : (list.routines[slot.index] || null)
                    height: editCol.implicitHeight + 28
                    radius: 10
                    color: Qt.alpha(Ui.accent, 0.06)
                    border.width: 1
                    border.color: Qt.alpha(Ui.accent, 0.4)

                    ColumnLayout {
                        id: editCol
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.top: parent.top
                        anchors.margins: 14
                        spacing: 8

                        QQC2.TextField {
                            id: nameField
                            Layout.fillWidth: true
                            placeholderText: "Name"
                            text: card.r ? card.r.name : ""
                            font.weight: Font.DemiBold
                            Component.onCompleted: if (!text.length) forceActiveFocus()
                        }
                        QQC2.TextField {
                            id: hintField
                            Layout.fillWidth: true
                            placeholderText: "A short note (optional)"
                            text: card.r ? (card.r.hint || "") : ""
                        }
                        RoutineEditor {
                            id: editor
                            Layout.fillWidth: true
                            presets: false
                            initial: card.r
                        }
                        RowLayout {
                            Layout.fillWidth: true
                            QQC2.Button {
                                visible: !slot.isNew
                                text: "Delete"
                                icon.name: "edit-delete"
                                onClicked: list.remove(slot.index)
                            }
                            Item { Layout.fillWidth: true }
                            QQC2.Button {
                                text: "Cancel"
                                onClicked: list.editing = -1
                            }
                            QQC2.Button {
                                text: slot.isNew ? "Add" : "Save"
                                icon.name: slot.isNew ? "list-add" : "document-save"
                                highlighted: true
                                enabled: { editor.revision; return editor.value().steps.length > 0 }
                                onClicked: {
                                    const v = editor.value()
                                    list.put(slot.index, { name: nameField.text.trim() || "My routine",
                                                           hint: hintField.text.trim(),
                                                           steps: v.steps, rounds: v.rounds, cue: v.cue })
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    Item { width: 1; height: 4 }

    Row {
        spacing: 6
        QQC2.Button {
            text: "New routine"
            icon.name: "list-add"
            enabled: list.routines.length < 50 && list.editing !== list.routines.length
            onClicked: list.editing = list.routines.length
        }
        QQC2.Button {
            text: "Restore built-in"
            icon.name: "edit-undo"
            flat: true
            onClicked: Ui.setSetting("restore_routines", "")
            QQC2.ToolTip.visible: hovered
            QQC2.ToolTip.delay: 400
            QQC2.ToolTip.text: "Puts back the routines Vaemur comes with that were deleted, keeping yours"
        }
    }
}
