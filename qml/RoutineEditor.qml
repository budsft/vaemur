import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami
import io.github.budsft.vaemur

// Edits a routine: named steps with durations, played in order for a
// number of rounds. The routines saved in Settings fill it in as presets
// (breathing, Pomodoro, stretching...), and it can save itself as one.
ColumnLayout {
    id: re

    /// The routine to start from ({steps:[{label,duration_ms,sound}], rounds,
    /// cue, pause_ms}) or null.
    property var initial: null
    /// Offer the saved routines as presets, and saving to them.
    property bool presets: true
    /// The name "Save to routines" uses.
    property string saveName: "My routine"
    /// A preset was picked (its name, for an empty timer name).
    signal presetPicked(string name)
    spacing: 8

    property int rounds: 1
    property bool cue: true
    /// The pause between steps (ms), or -1 for the one in Settings.
    property int pauseMs: -1
    /// Bumped on every change, for things that watch the routine.
    property int revision: 0

    ListModel { id: steps; onDataChanged: re.revision++; onCountChanged: re.revision++; onRowsMoved: re.revision++ }
    onRoundsChanged: revision++
    onCueChanged: revision++
    onPauseMsChanged: revision++

    function load(r) {
        steps.clear()
        if (!r || !r.steps)
            return
        for (const s of r.steps)
            steps.append({ label: s.label || "", ms: s.duration_ms, sound: s.sound || "inherit" })
        re.rounds = r.rounds === undefined ? 1 : r.rounds
        re.cue = r.cue === undefined ? true : r.cue
        re.pauseMs = r.pause_ms ?? -1
    }
    function loadPreset(p) {
        load(p)
        re.presetPicked(p.name)
    }
    /// The routine as an object ({steps, rounds, cue, pause_ms}); no steps
    /// when empty, no pause_ms for the one in Settings.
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
    /// The routine as JSON for App.setTimerRoutine ("" when it has no steps).
    function json() {
        const v = value()
        return v.steps.length ? JSON.stringify(v) : ""
    }
    /// Gives every step the sound in `family` that goes with its name (see
    /// Util.soundForStep), or the timer's chime.
    function fillSounds(family) {
        for (let i = 0; i < steps.count; i++)
            steps.setProperty(i, "sound", family === "inherit" ? family : Util.soundForStep(steps.get(i).label, family))
        re.cue = true
    }
    /// Saves the steps under `saveName` in Settings, replacing a routine of
    /// the same name.
    function saveToRoutines() {
        const v = value()
        if (!v.steps.length)
            return
        const name = re.saveName.trim() || "My routine"
        const list = Ui.settings.routines.slice()
        const at = list.findIndex(r => r.name === name)
        const entry = Object.assign({ name: name, hint: at >= 0 ? (list[at].hint || "") : "" }, v)
        if (at >= 0)
            list[at] = entry
        else
            list.push(entry)
        Ui.setSetting("routines", JSON.stringify(list))
        savedNote.restart()
    }
    readonly property double total: {
        re.revision
        let sum = 0
        for (let i = 0; i < steps.count; i++)
            sum += steps.get(i).ms
        return sum * Math.max(1, re.rounds)
    }
    /// What the pauses add to that: one between every two steps.
    readonly property double totalPauses: (re.pauseMs >= 0 ? re.pauseMs : Ui.settings.step_pause_ms)
        * (re.rounds === 0 ? steps.count : Math.max(0, steps.count * re.rounds - 1))

    Component.onCompleted: {
        load(initial)
        if (steps.count === 0) {
            const list = presets ? Ui.settings.routines : []
            const box = list.find(r => r.name === "Box breathing") || list[0]
            if (box)
                load(box)
            else
                steps.append({ label: "", ms: 60000, sound: "inherit" })
        }
    }
    Timer { id: savedNote; interval: 1800 }

    RowLayout {
        visible: re.presets
        Layout.fillWidth: true
        QQC2.ComboBox {
            id: presetBox
            Layout.fillWidth: true
            enabled: Ui.settings.routines.length > 0
            model: [{ name: Ui.settings.routines.length ? "Start from a routine…" : "No saved routines" }]
                   .concat(Ui.settings.routines)
            textRole: "name"
            currentIndex: 0
            onActivated: index => {
                if (index > 0)
                    re.loadPreset(Ui.settings.routines[index - 1])
                currentIndex = 0
            }
        }
        QQC2.Button {
            icon.name: savedNote.running ? "dialog-ok" : "document-save-as"
            text: savedNote.running ? "Saved" : "Save as routine"
            flat: true
            onClicked: re.saveToRoutines()
            QQC2.ToolTip.visible: hovered
            QQC2.ToolTip.delay: 400
            QQC2.ToolTip.text: "Keep these steps as “" + (re.saveName.trim() || "My routine")
                               + "” in the presets (edit them in Settings › Presets)"
        }
    }

    // The steps, in a box that grows to four rows and then scrolls, so a
    // long routine doesn't stretch the editor.
    QQC2.TextField { id: rowProbe; visible: false }
    Rectangle {
        Layout.fillWidth: true
        readonly property int shown: Math.min(4, steps.count)
        Layout.preferredHeight: shown * rowProbe.implicitHeight + Math.max(0, shown - 1) * stepList.spacing + 12
        radius: 10
        color: Qt.alpha(Kirigami.Theme.textColor, 0.03)
        border.width: 1
        border.color: Qt.alpha(Kirigami.Theme.textColor, 0.1)

        ListView {
            id: stepList
            anchors.fill: parent
            anchors.topMargin: 6
            anchors.bottomMargin: 6
            anchors.leftMargin: 12
            anchors.rightMargin: 4
            clip: true
            spacing: 4
            model: steps
            boundsBehavior: Flickable.StopAtBounds
            // Always on: the bar gets its own lane rather than covering the
            // buttons (Breeze still hides it while everything fits).
            QQC2.ScrollBar.vertical: QQC2.ScrollBar { id: stepBar; policy: QQC2.ScrollBar.AlwaysOn }
            readonly property bool scrolls: contentHeight > height + 1
            // Rows keep 12 px clear of the right edge, as on the left, or of
            // the scroll bar when there is one.
            readonly property real lane: scrolls ? stepBar.width + 12 : 8

            delegate: RowLayout {
                id: stepRow
                required property int index
                required property string label
                required property double ms
                required property string sound
                width: stepList.width - stepList.lane
                height: rowProbe.implicitHeight
                spacing: 4

                QQC2.Label {
                    text: (stepRow.index + 1) + "."
                    opacity: 0.6
                    Layout.preferredWidth: 20
                }
                QQC2.TextField {
                    // Step names are short: the field stops growing, and the
                    // spare room goes before the buttons.
                    Layout.fillWidth: true
                    Layout.maximumWidth: 180
                    text: stepRow.label
                    placeholderText: "Step " + (stepRow.index + 1)
                    onTextEdited: steps.setProperty(stepRow.index, "label", text)
                }
                QQC2.TextField {
                    id: dur
                    Layout.preferredWidth: 72
                    horizontalAlignment: Text.AlignHCenter
                    text: Util.formatShort(stepRow.ms)
                    readonly property double parsed: Util.parseDuration(text)
                    color: parsed > 0 ? Kirigami.Theme.textColor : Kirigami.Theme.negativeTextColor
                    QQC2.ToolTip.visible: activeFocus
                    QQC2.ToolTip.text: "Seconds, m:ss, or like 1m30s"
                    onEditingFinished: {
                        if (parsed > 0)
                            steps.setProperty(stepRow.index, "ms", Math.min(parsed, 100 * 3600000 - 1000))
                        text = Util.formatShort(steps.get(stepRow.index).ms)
                    }
                }
                Item { Layout.fillWidth: true }
                // What the step sounds like, by name where there is room.
                QQC2.AbstractButton {
                    id: soundButton
                    readonly property bool own: stepRow.sound !== "inherit"
                    readonly property bool named: stepRow.width >= 400
                    Layout.preferredWidth: named ? 98 : 26
                    Layout.preferredHeight: 26
                    text: Util.stepSoundShort(stepRow.sound)
                    enabled: re.cue
                    opacity: enabled ? 1 : 0.7
                    onClicked: soundPopup.openFor(stepRow.index, stepRow.sound, soundButton)
                    Accessible.name: "Sound of step " + (stepRow.index + 1) + ": " + Util.stepSoundName(stepRow.sound)
                    QQC2.ToolTip.visible: hovered && !soundPopup.opened
                    QQC2.ToolTip.delay: 700
                    QQC2.ToolTip.text: "Sound: " + Util.stepSoundName(stepRow.sound)
                    HoverHandler { cursorShape: Qt.PointingHandCursor }
                    background: Rectangle {
                        radius: 13
                        color: Qt.alpha(Kirigami.Theme.textColor, soundButton.hovered || soundButton.down ? 0.12
                                                                 : soundButton.own ? 0.07 : 0)
                        border.width: soundButton.visualFocus ? 2 : 0
                        border.color: Kirigami.Theme.focusColor
                    }
                    contentItem: Item {
                        Kirigami.Icon {
                            id: soundIcon
                            x: soundButton.named ? 8 : (parent.width - width) / 2
                            anchors.verticalCenter: parent.verticalCenter
                            width: 14
                            height: 14
                            isMask: true
                            source: stepRow.sound === "none" ? "audio-volume-muted" : "audio-volume-high"
                            color: Kirigami.Theme.textColor
                            opacity: soundButton.own ? 1 : 0.6
                        }
                        QQC2.Label {
                            visible: soundButton.named
                            anchors.left: soundIcon.right
                            anchors.leftMargin: 5
                            anchors.right: parent.right
                            anchors.rightMargin: 6
                            anchors.verticalCenter: parent.verticalCenter
                            text: soundButton.text
                            elide: Text.ElideRight
                            font.pointSize: Kirigami.Theme.smallFont.pointSize
                            opacity: soundButton.own ? 1 : 0.6
                        }
                    }
                }
                IconButton {
                    size: 26
                    icon: "go-up"
                    tip: "Earlier"
                    enabled: stepRow.index > 0
                    opacity: enabled ? 1 : 0.3
                    onClicked: steps.move(stepRow.index, stepRow.index - 1, 1)
                }
                IconButton {
                    size: 26
                    icon: "go-down"
                    tip: "Later"
                    enabled: stepRow.index < steps.count - 1
                    opacity: enabled ? 1 : 0.3
                    onClicked: steps.move(stepRow.index, stepRow.index + 1, 1)
                }
                IconButton {
                    size: 26
                    icon: "list-remove"
                    tip: "Remove"
                    enabled: steps.count > 1
                    opacity: enabled ? 1 : 0.3
                    onClicked: steps.remove(stepRow.index)
                }
            }
        }
    }

    RowLayout {
        Layout.fillWidth: true
        QQC2.Button {
            text: "Add step"
            icon.name: "list-add"
            flat: true
            enabled: steps.count < 64
            onClicked: {
                steps.append({ label: "", ms: steps.count ? steps.get(steps.count - 1).ms : 30000, sound: "inherit" })
                stepList.positionViewAtEnd()
            }
        }
        Item { Layout.fillWidth: true }
        QQC2.Label {
            opacity: 0.65
            text: steps.count + (steps.count === 1 ? " step" : " steps") + " · total " + Util.formatShort(re.total)
                  + (re.totalPauses >= 500 ? " + " + Util.formatShort(re.totalPauses) + " pauses" : "")
                  + (re.rounds === 0 ? " a round" : "")
        }
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: 8
        QQC2.Label { text: "Rounds:" }
        QQC2.SpinBox {
            from: 0
            to: 999
            value: re.rounds
            onValueModified: re.rounds = value
            textFromValue: (v, locale) => v === 0 ? "∞" : String(v)
            valueFromText: (t, locale) => t === "∞" ? 0 : parseInt(t)
        }
        QQC2.Label {
            Layout.fillWidth: true
            opacity: 0.6
            wrapMode: Text.Wrap
            font.pointSize: Kirigami.Theme.smallFont.pointSize
            text: "∞ keeps going until you stop it"
        }
    }
    RowLayout {
        Layout.fillWidth: true
        spacing: 8
        QQC2.Label { text: "Pause between steps:" }
        StepPauseBox {
            allowInherit: true
            pauseMs: re.pauseMs
            onPicked: ms => re.pauseMs = ms
        }
        Item { Layout.fillWidth: true }
    }
    RowLayout {
        Layout.fillWidth: true
        spacing: 8
        QQC2.Switch {
            text: "Sound at each step"
            checked: re.cue
            onToggled: {
                re.cue = checked
                checked = Qt.binding(() => re.cue)
            }
        }
        Item { Layout.fillWidth: true }
        QQC2.Button {
            text: "Set all"
            icon.name: "audio-volume-high"
            flat: true
            down: fillMenu.opened || pressed
            onClicked: fillMenu.opened ? fillMenu.close() : fillMenu.open()
            QQC2.ToolTip.visible: hovered && !fillMenu.opened
            QQC2.ToolTip.delay: 400
            QQC2.ToolTip.text: "Picks every step's sound from its name. To choose one step's, press the sound in its row."
            QQC2.Menu {
                id: fillMenu
                x: parent.width - width
                y: -height
                closePolicy: QQC2.Popup.CloseOnEscape | QQC2.Popup.CloseOnPressOutsideParent
                QQC2.MenuItem { text: "The timer's chime"; onTriggered: re.fillSounds("inherit") }
                QQC2.MenuSeparator {}
                QQC2.MenuItem { text: "Voice says the step"; onTriggered: re.fillSounds("voice") }
                QQC2.MenuItem { text: "Whisper says the step"; onTriggered: re.fillSounds("whisper") }
                QQC2.MenuItem { text: "Breathes along"; onTriggered: re.fillSounds("breath") }
            }
        }
    }

    StepSoundPopup {
        id: soundPopup
        onPicked: (step, sound) => steps.setProperty(step, "sound", sound)
    }
    // DevCapture opens it through Ui.
    Connections {
        target: Ui
        function onPickStepSound(step) { soundPopup.openFor(step, steps.get(step).sound, stepList.itemAtIndex(step)) }
    }
}
