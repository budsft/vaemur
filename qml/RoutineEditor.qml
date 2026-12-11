import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami
import io.github.budsft.vaemur

// Edits a routine: named steps with durations, played in order for a
// number of rounds. Presets fill it in (breathing, Pomodoro, stretching...).
ColumnLayout {
    id: re

    /// The routine to start from ({steps:[{label,duration_ms}], rounds, cue})
    /// or null.
    property var initial: null
    /// A preset was picked (its name, for an empty timer name).
    signal presetPicked(string name)
    spacing: 8

    property int rounds: 1
    property bool cue: true

    ListModel { id: steps }

    function load(r) {
        steps.clear()
        if (!r || !r.steps)
            return
        for (const s of r.steps)
            steps.append({ label: s.label || "", ms: s.duration_ms })
        re.rounds = r.rounds === undefined ? 1 : r.rounds
        re.cue = r.cue === undefined ? true : r.cue
    }
    function loadPreset(p) {
        steps.clear()
        for (const s of p.steps)
            steps.append({ label: s[0], ms: s[1] * 1000 })
        re.rounds = p.rounds
        re.presetPicked(p.name)
    }
    /// The routine as JSON for App.setTimerRoutine ("" when it has no steps).
    function json() {
        const list = []
        for (let i = 0; i < steps.count; i++) {
            const s = steps.get(i)
            if (s.ms > 0)
                list.push({ label: s.label, duration_ms: s.ms })
        }
        return list.length ? JSON.stringify({ steps: list, rounds: re.rounds, cue: re.cue }) : ""
    }
    readonly property double total: {
        let sum = 0
        for (let i = 0; i < steps.count; i++)
            sum += steps.get(i).ms
        return sum * Math.max(1, re.rounds)
    }

    Component.onCompleted: {
        load(initial)
        if (steps.count === 0)
            loadPreset(Util.routinePresets[1])
    }

    QQC2.ComboBox {
        Layout.fillWidth: true
        model: [{ name: "Start from a preset…" }].concat(Util.routinePresets)
        textRole: "name"
        currentIndex: 0
        onActivated: index => {
            if (index > 0)
                re.loadPreset(Util.routinePresets[index - 1])
            currentIndex = 0
        }
    }

    Repeater {
        model: steps
        delegate: RowLayout {
            id: stepRow
            required property int index
            required property string label
            required property double ms
            Layout.fillWidth: true
            spacing: 4

            QQC2.Label {
                text: (stepRow.index + 1) + "."
                opacity: 0.6
                Layout.preferredWidth: 20
            }
            QQC2.TextField {
                Layout.fillWidth: true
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

    RowLayout {
        Layout.fillWidth: true
        QQC2.Button {
            text: "Add step"
            icon.name: "list-add"
            flat: true
            enabled: steps.count < 64
            onClicked: steps.append({ label: "", ms: steps.count ? steps.get(steps.count - 1).ms : 30000 })
        }
        Item { Layout.fillWidth: true }
        QQC2.Label {
            opacity: 0.65
            text: "Total " + Util.formatShort(re.total) + (re.rounds === 0 ? " a round" : "")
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
    QQC2.Switch {
        text: "Soft cue at each step (the chime, once)"
        checked: re.cue
        onToggled: re.cue = checked
    }
}
