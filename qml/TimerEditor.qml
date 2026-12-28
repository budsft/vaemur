import QtQuick
import org.kde.kirigami as Kirigami
import io.github.budsft.vaemur

// Create (row = -1) or edit a timer in the current group, or edit a group's
// template: a dial to set it by, with the buttons of a timer card under it.
// Its look and a routine's steps have pages of their own.
Item {
    id: editor

    property int row: -1
    /// The group whose template to edit instead, or -1.
    property int templateOf: -1
    /// The sheet leaves the margins and the close button to us.
    readonly property bool ownFrame: true
    /// "main", "look" or "steps".
    property string page: "main"
    readonly property Item shownPage: page === "look" ? look : page === "steps" ? steps : main

    readonly property alias draft: draft

    signal done()

    implicitWidth: page === "steps" ? 508 : page === "look" ? 384 : 348
    implicitHeight: shownPage.implicitHeight + 40

    TimerDraft {
        id: draft
        row: editor.row
        isTemplate: editor.templateOf >= 0
        groupIndex: isTemplate ? editor.templateOf : App.currentGroup
    }

    function go(to) {
        if (page === "steps")
            keepSteps()
        page = to
        editor.forceActiveFocus()
    }
    function keepSteps() {
        const edited = stepsLoader.item ? stepsLoader.item.value() : null
        if (edited && edited.steps.length)
            draft.routine = edited
    }
    /// Saves, and starts a new timer (or adds one from the template) if asked.
    function save(start) {
        if (draft.isTemplate)
            draft.saveTemplate(start)
        else
            draft.save(start)
        editor.done()
    }

    Component.onCompleted: {
        Ui.editorTab = 0
        name.forceActiveFocus()
    }
    // Enter starts (or saves) from the dial; Escape goes back to it first.
    Keys.onReturnPressed: event => page === "main" ? save(draft.isNew) : event.accepted = false
    Keys.onEnterPressed: event => page === "main" ? save(draft.isNew) : event.accepted = false
    Keys.onShortcutOverride: event => event.accepted = event.key === Qt.Key_Escape && page !== "main"
    Keys.onEscapePressed: go("main")

    // DevCapture turns pages through Ui.
    Connections {
        target: Ui
        function onEditorTabChanged() { editor.go(Ui.editorTab === 1 ? "look" : Ui.editorTab === 3 ? "steps" : "main") }
        function onPickStepSound(step) {
            if (editor.page === "steps")
                return
            editor.go("steps")
            soundLater.step = step
            soundLater.start()
        }
    }
    Timer {
        id: soundLater
        property int step: 0
        interval: 60
        onTriggered: Ui.pickStepSound(step)
    }

    component PageTitle: Item {
        id: head
        property string text
        default property alias action: actions.data
        width: parent ? parent.width : 0
        implicitHeight: 30
        IconButton {
            x: -6
            size: 30
            icon: "arrow-left"
            tip: "Back"
            onClicked: editor.go("main")
        }
        Text {
            x: 32
            anchors.verticalCenter: parent.verticalCenter
            text: head.text
            color: Kirigami.Theme.textColor
            font.pixelSize: 16
            font.weight: Font.DemiBold
        }
        Row {
            id: actions
            anchors.right: parent.right
            anchors.rightMargin: -8
            anchors.verticalCenter: parent.verticalCenter
        }
    }

    // -- the dial ------------------------------------------------------------
    Column {
        id: main
        visible: editor.page === "main"
        x: 22
        y: 20
        width: parent.width - 44

        Item {
            width: parent.width
            height: 28
            NameField {
                id: name
                x: 34
                width: parent.width - 68
                anchors.verticalCenter: parent.verticalCenter
                hint: draft.isTemplate ? "Name for new timers" : draft.isNew ? "New timer in " + draft.group.name : "Timer"
                accent: draft.accent
                text: draft.name
                onTextEdited: draft.name = text
                // A routine can bring its name along.
                Connections {
                    target: draft
                    function onNameChanged() { if (name.text !== draft.name) name.text = draft.name }
                }
            }
            IconButton {
                anchors.right: parent.right
                anchors.rightMargin: -5
                anchors.verticalCenter: parent.verticalCenter
                size: 28
                activeFocusOnTab: false
                opacity: hovered ? 1 : 0.7
                icon: "window-close"
                tip: "Close"
                onClicked: editor.done()
            }
        }
        Text {
            visible: draft.isTemplate
            width: parent.width
            topPadding: 2
            horizontalAlignment: Text.AlignHCenter
            elide: Text.ElideRight
            text: "New timers in " + draft.group.name + " start like this"
            color: Kirigami.Theme.textColor
            opacity: 0.6
            font.pixelSize: 12
        }
        Item { width: 1; height: 10 }
        DialInput {
            anchors.horizontalCenter: parent.horizontalCenter
            // Room for the template's extra lines.
            width: draft.isTemplate ? 228 : 252
            height: width
            draft: draft
            onStepsRequested: editor.go("steps")
        }
        Item { width: 1; height: 14 }
        Item {
            width: parent.width
            height: 28
            PresetRow {
                visible: draft.kind !== "routine"
                anchors.fill: parent
                draft: draft
            }
            // Which routine; its last entry opens the steps.
            Rectangle {
                id: routinePill
                visible: draft.kind === "routine"
                anchors.horizontalCenter: parent.horizontalCenter
                width: Math.min(parent.width, routineName.implicitWidth + 46)
                height: 28
                radius: 14
                color: Qt.alpha(Kirigami.Theme.textColor, routineHover.hovered || activeFocus || routines.opened ? 0.11 : 0.06)
                activeFocusOnTab: visible
                Keys.onSpacePressed: routines.open()
                Text {
                    id: routineName
                    x: 14
                    width: parent.width - 42
                    anchors.verticalCenter: parent.verticalCenter
                    elide: Text.ElideRight
                    text: draft.savedRoutine ? draft.savedRoutine.name : "Own steps"
                    color: Kirigami.Theme.textColor
                    font.pixelSize: 13
                    font.weight: Font.Medium
                }
                Kirigami.Icon {
                    anchors.right: parent.right
                    anchors.rightMargin: 11
                    anchors.verticalCenter: parent.verticalCenter
                    width: 12
                    height: 12
                    source: "arrow-down"
                    isMask: true
                    color: Kirigami.Theme.textColor
                    opacity: 0.7
                }
                HoverHandler { id: routineHover; cursorShape: Qt.PointingHandCursor }
                TapHandler { onTapped: routines.open() }
                PickList {
                    id: routines
                    x: (parent.width - width) / 2
                    y: parent.height + 6
                    accent: draft.accent
                    value: draft.savedRoutine ? draft.savedRoutine.name : ""
                    options: [{ key: "", name: "Edit steps…" }].concat(Ui.settings.routines.map(
                        r => ({ key: r.name, name: r.name, category: Util.formatShort(r.steps.reduce((sum, s) => sum + s.duration_ms, 0) * Math.max(1, r.rounds ?? 1)) })))
                    onPicked: key => {
                        const r = Ui.settings.routines.find(r => r.name === key)
                        if (r)
                            draft.useRoutine(r)
                        else
                            editor.go("steps")
                    }
                }
                Accessible.role: Accessible.ComboBox
                Accessible.name: "Routine: " + routineName.text
            }
        }
        Item { width: 1; height: 14 }
        Segments {
            width: parent.width
            value: draft.kind
            options: [
                { key: "duration", name: "Duration", hint: "Counts down for a set time" },
                { key: "endsAt", name: "Ends at", hint: "Counts down to a time of day, like 5:30 PM" },
                { key: "routine", name: "Routine", hint: "Steps in sequence, like breathing, stretching or Pomodoro" }
            ]
            onPicked: key => draft.kind = key
        }
        Item { width: 1; height: draft.isTemplate ? 4 : 18 }
        Item {
            visible: draft.isTemplate
            width: parent.width
            height: 44
            Text {
                x: 6
                anchors.verticalCenter: parent.verticalCenter
                text: "Start right away when added"
                color: Kirigami.Theme.textColor
                font.pixelSize: 13
            }
            Toggle {
                anchors.right: parent.right
                anchors.rightMargin: 6
                anchors.verticalCenter: parent.verticalCenter
                name: "Start right away when added"
                accent: draft.accent
                on: draft.autoStart
                onToggled: on => draft.autoStart = on
            }
        }

        // As on a card: one big button, small ones to its sides.
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 12
            IconButton {
                anchors.verticalCenter: parent.verticalCenter
                size: 38
                icon: "draw-brush"
                tip: "Look"
                onClicked: editor.go("look")
            }
            IconButton {
                id: chimeButton
                anchors.verticalCenter: parent.verticalCenter
                size: 38
                icon: draft.sound ? "notifications" : "notifications-disabled"
                iconColor: draft.sound ? draft.accent : Kirigami.Theme.textColor
                // Out of the way of the list it opens.
                tip: chimes.opened ? "" : draft.sound ? "Chime: " + Util.chimeName(draft.chime === "inherit" ? draft.defaultChime : draft.chime) : "Silent"
                onClicked: chimes.open()
                PickList {
                    id: chimes
                    x: (parent.width - width) / 2
                    y: -height - 6
                    accent: draft.accent
                    value: draft.sound ? draft.chime : "silent"
                    options: [{ key: "silent", name: "Silent" },
                              { key: "inherit", name: "Default (" + Util.chimeName(draft.defaultChime) + ")" },
                              { key: "random", name: "Random" }].concat(Util.chimes)
                    // Picking one plays it.
                    onPicked: key => {
                        draft.sound = key !== "silent"
                        if (!draft.sound)
                            return
                        draft.chime = key
                        Native.previewChime(Util.pickChime(key === "inherit" ? draft.defaultChime : key))
                    }
                }
            }
            IconButton {
                size: 58
                iconSize: 28
                icon: draft.isNew ? "media-playback-start" : "dialog-ok-apply"
                fill: draft.buttonColor
                iconColor: Util.ink(draft.buttonColor)
                tip: draft.isNew ? "Start" : "Save"
                onClicked: editor.save(draft.isNew)
            }
            IconButton {
                anchors.verticalCenter: parent.verticalCenter
                size: 38
                // A routine has rounds instead.
                enabled: draft.kind !== "routine"
                opacity: enabled ? 1 : 0.3
                icon: "media-playlist-repeat"
                iconColor: draft.repeat && enabled ? draft.accent : Kirigami.Theme.textColor
                fill: draft.repeat && enabled ? Qt.alpha(draft.accent, 0.2) : "transparent"
                tip: draft.kind === "endsAt" ? (draft.repeat ? "Every day at this time" : "Once; press for every day")
                                             : (draft.repeat ? "Starts again when done" : "Repeat")
                onClicked: draft.repeat = !draft.repeat
            }
            IconButton {
                anchors.verticalCenter: parent.verticalCenter
                size: 38
                icon: draft.existing ? "edit-delete" : "list-add"
                tip: draft.existing ? "Delete" : draft.isTemplate ? "Save, and add a timer from it" : "Add without starting"
                onClicked: {
                    if (!draft.existing) {
                        editor.save(draft.isTemplate)
                        return
                    }
                    App.removeTimer(draft.groupIndex, editor.row)
                    editor.done()
                }
            }
        }
    }

    // -- its look ------------------------------------------------------------
    Column {
        id: look
        visible: editor.page === "look"
        x: 24
        y: 20
        width: parent.width - 48
        spacing: 16
        PageTitle { text: "Look" }
        Loader {
            width: parent.width
            active: look.visible
            sourceComponent: LookPage { draft: editor.draft }
        }
    }

    // -- a routine's steps ---------------------------------------------------
    Column {
        id: steps
        /// The name "Save as routine" uses.
        readonly property string savedAs: draft.name.trim() || (draft.isTemplate ? draft.group.name : "My routine")
        /// Keeps the steps under that name in Settings, replacing a routine
        /// that has it.
        function saveRoutine() {
            const list = Ui.settings.routines.slice()
            const at = list.findIndex(r => r.name === savedAs)
            const entry = Object.assign({ name: savedAs, hint: at >= 0 ? list[at].hint || "" : "" }, stepsLoader.item.value())
            if (at >= 0)
                list[at] = entry
            else
                list.push(entry)
            Ui.setSetting("routines", JSON.stringify(list))
        }
        visible: editor.page === "steps"
        x: 24
        y: 20
        width: parent.width - 48
        spacing: 14
        PageTitle {
            text: "Steps"
            TextButton {
                icon: saved.running ? "dialog-ok" : "document-save"
                text: saved.running ? "Saved" : "Save as routine"
                tip: "Keep these steps as “" + steps.savedAs + "” in Settings › Presets, to pick for any timer"
                onClicked: {
                    editor.keepSteps()
                    steps.saveRoutine()
                    saved.restart()
                }
                Timer { id: saved; interval: 1800 }
            }
        }
        Loader {
            id: stepsLoader
            width: parent.width
            active: steps.visible
            sourceComponent: RoutineEditor {
                initial: draft.routine
                accent: draft.accent
            }
        }
    }
}
