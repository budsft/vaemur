import QtQuick
import org.kde.kirigami as Kirigami
import io.github.budsft.vaemur

// Edits a routine: named steps with durations and sounds, played in order
// for a number of rounds. A strip over the list shows how the steps share
// a round, as the timer editor's dial does. Steps are dragged by their
// numbers to reorder.
Column {
    id: re

    /// The routine to start from ({steps:[{label,duration_ms,sound}], rounds,
    /// cue, pause_ms}) or null.
    property var initial: null
    property color accent: Ui.accent
    /// Steps shown before the list scrolls.
    property int shownSteps: 5

    /// How many times over, 0 for until stopped.
    property int rounds: 1
    property bool cue: true
    /// The pause between steps (ms), or -1 for the one in Settings.
    property int pauseMs: -1
    /// Bumped on every change to the steps.
    property int revision: 0
    /// The step under the pointer in the list or the strip, or -1.
    property int hot: -1

    ListModel { id: steps; onDataChanged: re.revision++; onCountChanged: re.revision++; onRowsMoved: re.revision++ }

    function load(r) {
        steps.clear()
        for (const s of r && r.steps ? r.steps : [])
            steps.append({ label: s.label || "", ms: s.duration_ms, sound: s.sound || "inherit" })
        if (!steps.count)
            steps.append({ label: "", ms: 60000, sound: "inherit" })
        re.rounds = r ? r.rounds ?? 1 : 1
        re.cue = r ? r.cue ?? true : true
        re.pauseMs = r ? r.pause_ms ?? -1 : -1
    }
    /// The routine as an object ({steps, rounds, cue, pause_ms}); no pause_ms
    /// for the one in Settings.
    function value() {
        const list = []
        for (let i = 0; i < steps.count; i++) {
            const s = steps.get(i)
            if (s.ms > 0)
                list.push({ label: s.label, duration_ms: s.ms, sound: s.sound })
        }
        const v = { steps: list, rounds: re.rounds, cue: re.cue }
        if (re.pauseMs >= 0)
            v.pause_ms = re.pauseMs
        return v
    }
    /// Gives every step the sound in `family` that goes with its name (see
    /// Util.soundForStep), or the timer's chime.
    function fillSounds(family) {
        for (let i = 0; i < steps.count; i++)
            steps.setProperty(i, "sound", family === "inherit" ? family : Util.soundForStep(steps.get(i).label, family))
        re.cue = true
    }
    function addStep() {
        steps.append({ label: "", ms: steps.get(steps.count - 1).ms, sound: "inherit" })
        editStep(steps.count - 1)
    }
    /// Puts the cursor in a step's name.
    function editStep(i) {
        list.positionViewAtIndex(i, ListView.Contain)
        Qt.callLater(() => { const row = list.itemAtIndex(i); if (row) row.edit() })
    }

    readonly property double roundMs: {
        re.revision
        let sum = 0
        for (let i = 0; i < steps.count; i++)
            sum += steps.get(i).ms
        return sum
    }
    /// What the pauses add: one between every two steps.
    readonly property double pausesMs: (re.pauseMs >= 0 ? re.pauseMs : Ui.settings.step_pause_ms)
        * (re.rounds === 0 ? steps.count : Math.max(0, steps.count * re.rounds - 1))

    Component.onCompleted: load(initial)

    // -- the round at a glance -------------------------------------------------
    Row {
        id: strip
        width: parent.width
        height: 20
        spacing: steps.count > 24 ? 1 : 3
        readonly property real room: width - spacing * (steps.count - 1)
        Repeater {
            model: steps
            Item {
                id: part
                required property int index
                required property double ms
                width: strip.room * ms / Math.max(1, re.roundMs)
                height: strip.height
                Rectangle {
                    y: 2
                    width: parent.width
                    height: 7
                    radius: Math.min(3.5, width / 2)
                    color: Qt.alpha(re.accent, part.index % 2 ? 0.42 : 1)
                    opacity: re.hot < 0 || re.hot === part.index ? 1 : 0.4
                    Behavior on opacity { NumberAnimation { duration: 120 } }
                }
                Behavior on width { NumberAnimation { duration: 160 * Ui.motion; easing.type: Easing.OutCubic } }
                HoverHandler {
                    cursorShape: Qt.PointingHandCursor
                    onHoveredChanged: if (hovered) re.hot = part.index; else if (re.hot === part.index) re.hot = -1
                }
                TapHandler { onTapped: re.editStep(part.index) }
            }
        }
    }

    // -- the steps ---------------------------------------------------------------
    ListView {
        id: list
        readonly property real rowHeight: 38
        readonly property bool scrolls: contentHeight > height + 1
        /// Being dragged to another place.
        property int held: -1
        // The rows' fills reach out to the sides, their text lines up.
        x: -10
        width: parent.width + 20
        height: Math.min(re.shownSteps + (steps.count > re.shownSteps ? 0.5 : 0), steps.count) * rowHeight
        clip: true
        model: steps
        boundsBehavior: Flickable.StopAtBounds
        interactive: scrolls && held < 0
        move: Transition { NumberAnimation { property: "y"; duration: 140 * Ui.motion; easing.type: Easing.OutCubic } }
        moveDisplaced: Transition { NumberAnimation { property: "y"; duration: 140 * Ui.motion; easing.type: Easing.OutCubic } }

        delegate: Rectangle {
            id: row
            required property int index
            required property string label
            required property double ms
            required property string sound
            readonly property bool lit: rowHover.hovered && list.held < 0 || list.held === index
            function edit() { nameInput.forceActiveFocus(); nameInput.selectAll() }

            width: list.width
            height: list.rowHeight
            z: list.held === index ? 2 : 1
            radius: 10
            color: list.held === index ? Qt.tint(Kirigami.Theme.backgroundColor, Qt.alpha(re.accent, 0.22))
                 : lit || re.hot === index ? Qt.alpha(Kirigami.Theme.textColor, 0.05) : "transparent"

            HoverHandler {
                id: rowHover
                onHoveredChanged: if (hovered) re.hot = row.index; else if (re.hot === row.index) re.hot = -1
            }

            // Its number, a grip under the pointer. The arrow keys move the
            // step too.
            Item {
                id: grip
                x: 6
                width: 26
                height: parent.height
                activeFocusOnTab: true
                function moveTo(i) {
                    i = Math.max(0, Math.min(steps.count - 1, i))
                    if (i === row.index)
                        return
                    if (list.held >= 0)
                        list.held = i
                    steps.move(row.index, i, 1)
                    re.hot = i
                    list.positionViewAtIndex(i, ListView.Contain)
                }
                Keys.onUpPressed: moveTo(row.index - 1)
                Keys.onDownPressed: moveTo(row.index + 1)
                Rectangle {
                    anchors.centerIn: parent
                    width: 24
                    height: 24
                    radius: 7
                    visible: grip.activeFocus
                    color: Qt.alpha(re.accent, 0.25)
                }
                Text {
                    visible: !gripIcon.visible
                    anchors.centerIn: parent
                    text: row.index + 1
                    color: Kirigami.Theme.textColor
                    opacity: 0.5
                    font.pixelSize: 12
                    font.features: { "tnum": 1 }
                }
                Kirigami.Icon {
                    id: gripIcon
                    visible: steps.count > 1 && (row.lit || grip.activeFocus)
                    anchors.centerIn: parent
                    width: 16
                    height: 16
                    source: "handle-sort"
                    isMask: true
                    color: Kirigami.Theme.textColor
                    opacity: 0.7
                }
                MouseArea {
                    anchors.fill: parent
                    enabled: steps.count > 1
                    preventStealing: true
                    cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                    onPressed: list.held = row.index
                    onReleased: list.held = -1
                    onCanceled: list.held = -1
                    onPositionChanged: event => {
                        if (pressed)
                            grip.moveTo(Math.floor(mapToItem(list.contentItem, event.x, event.y).y / list.rowHeight))
                    }
                }
                Accessible.role: Accessible.Button
                Accessible.name: "Move step " + (row.index + 1)
            }

            FieldText {
                id: nameInput
                anchors.left: grip.right
                anchors.leftMargin: 2
                anchors.right: soundButton.left
                anchors.rightMargin: 6
                anchors.verticalCenter: parent.verticalCenter
                accent: re.accent
                text: row.label
                hint: "Step " + (row.index + 1)
                name: "Name of step " + (row.index + 1)
                onEdited: text => steps.setProperty(row.index, "label", text)
                onAccepted: if (row.index < steps.count - 1) re.editStep(row.index + 1)
            }

            // What the step sounds like, by name where there is room.
            Rectangle {
                id: soundButton
                readonly property bool own: row.sound !== "inherit"
                readonly property bool named: row.width >= 380
                anchors.right: timeInput.left
                anchors.rightMargin: 4
                anchors.verticalCenter: parent.verticalCenter
                width: named ? 114 : 28
                height: 26
                radius: 13
                enabled: re.cue
                opacity: !enabled ? 0.35 : own || soundHover.hovered || activeFocus ? 1 : 0.6
                color: soundHover.hovered || activeFocus ? Qt.alpha(Kirigami.Theme.textColor, 0.1)
                     : own ? Qt.alpha(Kirigami.Theme.textColor, 0.06) : "transparent"
                activeFocusOnTab: true
                Keys.onSpacePressed: sounds.openFor(row.index, row.sound, soundButton)
                Keys.onReturnPressed: sounds.openFor(row.index, row.sound, soundButton)
                Kirigami.Icon {
                    id: soundIcon
                    x: soundButton.named ? 9 : (parent.width - width) / 2
                    anchors.verticalCenter: parent.verticalCenter
                    width: 14
                    height: 14
                    isMask: true
                    source: row.sound === "none" ? "audio-volume-muted" : "audio-volume-high"
                    color: Kirigami.Theme.textColor
                }
                Text {
                    visible: soundButton.named
                    anchors.left: soundIcon.right
                    anchors.leftMargin: 6
                    anchors.right: parent.right
                    anchors.rightMargin: 8
                    anchors.verticalCenter: parent.verticalCenter
                    text: Util.stepSoundShort(row.sound)
                    elide: Text.ElideRight
                    color: Kirigami.Theme.textColor
                    font.pixelSize: 12
                }
                HoverHandler { id: soundHover; cursorShape: Qt.PointingHandCursor }
                TapHandler { onTapped: sounds.openFor(row.index, row.sound, soundButton) }
                Tip { shown: soundHover.hovered && !sounds.opened; text: "Sound: " + Util.stepSoundName(row.sound) }
                Accessible.role: Accessible.Button
                Accessible.name: "Sound of step " + (row.index + 1) + ": " + Util.stepSoundName(row.sound)
            }

            FieldText {
                id: timeInput
                anchors.right: removeButton.left
                anchors.rightMargin: 2
                anchors.verticalCenter: parent.verticalCenter
                width: 66
                accent: re.accent
                horizontalAlignment: TextInput.AlignRight
                text: Util.formatShort(row.ms)
                name: "Length of step " + (row.index + 1)
                tip: "Seconds, m:ss, or like 1m30s"
                valid: Util.parseDuration(shown) > 0
                function put(ms) {
                    steps.setProperty(row.index, "ms", Math.max(1000, Math.min(100 * 3600000 - 1000, ms)))
                    reset()
                }
                onFinished: text => {
                    const ms = Util.parseDuration(text)
                    if (ms > 0)
                        put(ms)
                    else
                        reset()
                }
                // By a second, five from a minute up, a minute from ten.
                onStepped: by => put(row.ms + by * (row.ms < 60000 ? 1000 : row.ms < 600000 ? 5000 : 60000))
            }

            IconButton {
                id: removeButton
                anchors.right: parent.right
                anchors.rightMargin: list.scrolls ? 12 : 6
                anchors.verticalCenter: parent.verticalCenter
                size: 26
                icon: "window-close"
                tip: "Remove"
                enabled: steps.count > 1
                opacity: !enabled ? 0 : row.lit || activeFocus ? 0.9 : 0.3
                onClicked: steps.remove(row.index)
            }
        }

        // How far down a long routine is.
        Rectangle {
            visible: list.scrolls
            anchors.right: parent.right
            anchors.rightMargin: 3
            y: list.visibleArea.yPosition * list.height
            width: 3
            height: list.visibleArea.heightRatio * list.height
            radius: 1.5
            color: Kirigami.Theme.textColor
            opacity: 0.25
        }
    }

    Item {
        width: parent.width
        height: 42
        TextButton {
            x: -10
            anchors.verticalCenter: parent.verticalCenter
            text: "Add step"
            icon: "list-add"
            enabled: steps.count < 64
            onClicked: re.addStep()
        }
        Text {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            color: Kirigami.Theme.textColor
            opacity: 0.6
            font.pixelSize: 12
            font.features: { "tnum": 1 }
            text: Util.formatShort(re.roundMs * Math.max(1, re.rounds)) + (re.rounds === 0 ? " a round" : " in all")
                  + (re.pausesMs >= 500 ? ", " + Util.formatShort(re.pausesMs) + " of pauses" : "")
        }
    }

    // -- how it plays ------------------------------------------------------------
    SettingLine {
        width: parent.width
        label: "Rounds"
        note: re.rounds === 0 ? "until you stop it" : ""
        Stepper {
            anchors.verticalCenter: parent.verticalCenter
            accent: re.accent
            name: "Rounds"
            to: 999
            value: re.rounds
            // Below one is endless.
            label: v => v === 0 ? "∞" : String(v)
            onMoved: v => re.rounds = v
        }
    }
    PickLine {
        width: parent.width
        label: "Pause between steps"
        accent: re.accent
        value: String(re.pauseMs)
        options: {
            const name = ms => ms <= 0 ? "None" : (ms / 1000).toLocaleString(Qt.locale(), "f", ms % 1000 ? 1 : 0) + " s"
            return [{ key: "-1", name: "Default (" + name(Ui.settings.step_pause_ms) + ")" }].concat(
                Array.from({ length: 21 }, (_, i) => ({ key: String(i * 500), name: name(i * 500) })))
        }
        onPicked: key => re.pauseMs = +key
    }
    SettingLine {
        width: parent.width
        label: "Sound at each step"
        TextButton {
            id: fill
            anchors.verticalCenter: parent.verticalCenter
            visible: re.cue
            text: "Set all"
            tip: families.opened ? "" : "Picks every step's sound from its name. To choose one step's, press the sound in its row."
            onClicked: families.open()
            PickList {
                id: families
                x: parent.width - width
                y: -height - 6
                accent: re.accent
                options: [{ key: "inherit", name: "The timer's chime" }, { key: "voice", name: "Voice says the step" },
                          { key: "whisper", name: "Whisper says the step" }, { key: "breath", name: "Breathes along" }]
                onPicked: key => re.fillSounds(key)
            }
        }
        Toggle {
            anchors.verticalCenter: parent.verticalCenter
            name: "Sound at each step"
            accent: re.accent
            on: re.cue
            onToggled: on => re.cue = on
        }
    }

    StepSoundPopup {
        id: sounds
        accent: re.accent
        onPicked: (step, sound) => steps.setProperty(step, "sound", sound)
    }
    // DevCapture opens it through Ui.
    Connections {
        target: Ui
        function onPickStepSound(step) { sounds.openFor(step, steps.get(step).sound, list.itemAtIndex(step)) }
    }
}
