import QtQuick
import io.github.budsft.vaemur

// Everything the timer editor edits, for a new timer (row = -1), one that
// exists, or a group's template, and how it all resolves: what the timer
// will look like, when it will end. Controls write straight to it; save()
// hands it to the app.
QtObject {
    id: draft

    required property int row
    /// The template of the group, which its new timers start from.
    property bool isTemplate: false
    readonly property bool isNew: row < 0 && !isTemplate
    /// The group the editor was opened in, whichever is shown later.
    property int groupIndex: App.currentGroup
    readonly property var group: Ui.groups[groupIndex] || Ui.fallbackGroup
    readonly property var tpl: group.template
    readonly property var existing: row < 0 ? null : JSON.parse(App.timerJson(groupIndex, row))

    property string name: existing ? existing.label : (tpl.label || "")
    /// "duration", "endsAt" or "routine".
    property string kind: {
        const routine = existing ? existing.routine : tpl.routine
        const endsAt = existing ? existing.endsAt : (tpl.ends_at ?? -1)
        return routine ? "routine" : endsAt >= 0 ? "endsAt" : "duration"
    }
    property double ms: existing ? existing.durationMs : tpl.duration_ms
    /// The minute of the day to end at.
    property int minute: {
        const m = existing ? existing.endsAt : (tpl.ends_at ?? -1)
        return m >= 0 ? m : soon[0]
    }
    /// {steps:[{label,duration_ms,sound}], rounds, cue, pause_ms}
    property var routine: (existing ? existing.routine : tpl.routine) || firstRoutine()
    property bool repeat: existing ? existing.repeat : tpl.repeat
    property bool sound: existing ? existing.sound : tpl.sound
    property string chime: existing ? existing.chime : (tpl.chime || "inherit")
    property string color: existing ? existing.color : "inherit"
    /// {ring, button, card}, or null for the group's choice.
    property var parts: existing ? existing.colorParts : null
    property string animation: existing ? existing.animation : isTemplate ? tpl.animation : "inherit"
    property string progress: existing ? existing.progress : (tpl.progress || "inherit")
    property string light: existing ? existing.light : (tpl.light || "inherit")
    property string card: existing ? existing.card : (tpl.card || "inherit")
    property string digits: existing ? existing.digits : (tpl.digits || "inherit")

    /// A template's: N starts the timers it adds.
    property bool autoStart: tpl.auto_start

    // Assigning it drops the binding, so switching groups under the open
    // editor (Ctrl+1…9) doesn't move the timer.
    Component.onCompleted: groupIndex = groupIndex

    // -- time ----------------------------------------------------------------
    /// Ticks, so "ends 5:47 PM" stays right while the editor is open.
    property double now: Date.now()
    property Timer ticker: Timer {
        interval: 1000
        repeat: true
        running: true
        onTriggered: draft.now = Date.now()
    }
    /// The next half hours, the first at least 10 minutes off.
    readonly property var soon: {
        const d = new Date(Date.now() + 10 * 60000)
        const first = Math.ceil((d.getHours() * 60 + d.getMinutes()) / 30)
        return [0, 1, 2, 3, 4].map(i => (first + i) * 30 % 1440)
    }
    /// How far off `minute` is, in whole minutes (ms).
    readonly property double untilMs: Math.max(60000,
        Math.ceil((Util.nextClockTime(minute, now) - now) / 60000) * 60000)
    readonly property bool tomorrow: new Date(Util.nextClockTime(minute, now)).getDate() !== new Date(now).getDate()
    /// "ends 5:47 PM" or "tomorrow, in 9 h 5 min".
    readonly property string when: kind === "endsAt"
        ? (tomorrow ? "tomorrow, in " : "in ") + Util.formatDuration(untilMs)
        : "ends " + Util.clockTime(now + ms)

    // -- routine -------------------------------------------------------------
    readonly property var steps: routine ? routine.steps : []
    readonly property double roundMs: steps.reduce((sum, s) => sum + s.duration_ms, 0)
    /// The saved routine with these steps, if there is one.
    readonly property var savedRoutine: Ui.settings.routines.find(r => routineKey(r) === routineKey(routine)) || null
    function routineKey(r) {
        return r ? JSON.stringify([r.rounds ?? 1, r.steps.map(s => [s.label, s.duration_ms])]) : ""
    }
    function firstRoutine() {
        const list = Ui.settings.routines
        return list.find(r => r.name === "Box breathing") || list[0]
            || { steps: [{ label: "", duration_ms: 60000, sound: "inherit" }], rounds: 1, cue: true }
    }
    /// Takes a saved routine, and its name unless the timer has its own.
    function useRoutine(r) {
        if (!name.trim().length || Ui.settings.routines.some(o => o.name === name))
            name = r.name
        routine = r
    }

    // -- look ----------------------------------------------------------------
    /// What "Default" stands for: the template's choice, else Settings'.
    function fallback(key, setting) {
        return !isTemplate && tpl[key] && tpl[key] !== "inherit" ? tpl[key] : Ui.settings[setting]
    }
    readonly property string defaultChime: fallback("chime", "chime")
    readonly property string defaultAnimation: fallback("animation", "animation")
    readonly property string defaultProgress: fallback("progress", "progress")
    readonly property string defaultLight: fallback("light", "ring_light")
    readonly property string defaultCard: fallback("card", "card_look")
    readonly property string defaultDigits: fallback("digits", "digits")
    /// "#rrggbb" or "none", the group's resolved.
    readonly property string colorKey: color === "inherit" ? group.accentKey : color
    readonly property color accent: Ui.accentColor(colorKey)
    readonly property var shownParts: parts || group.colorParts
    readonly property color ringColor: Ui.partColor(colorKey, shownParts, "ring")
    readonly property color buttonColor: Ui.partColor(colorKey, shownParts, "button")
    readonly property color lookColor: colorKey !== "none" && shownParts.card ? colorKey : Ui.neutralLook
    function togglePart(part) {
        const p = { ring: shownParts.ring, button: shownParts.button, card: shownParts.card }
        p[part] = !p[part]
        const g = group.colorParts
        parts = p.ring === g.ring && p.button === g.button && p.card === g.card ? null : p
    }

    // -- saving --------------------------------------------------------------
    readonly property string routineJson: kind === "routine" && steps.length
        ? JSON.stringify({ steps: steps, rounds: routine.rounds, cue: routine.cue, pause_ms: routine.pause_ms }) : ""
    readonly property int endsAt: kind === "endsAt" ? minute : -1

    /// Saves the template, and adds a timer from it if asked.
    function saveTemplate(add) {
        const g = groupIndex
        const choices = { chime: chime, progress: progress, card: card, digits: digits, light: light,
                          routine: routineJson, endsAt: endsAt }
        App.setTemplate(g, name, ms, animation, repeat, sound, autoStart)
        App.setTemplateChime(g, choices.chime)
        App.setTemplateProgress(g, choices.progress)
        App.setTemplateCard(g, choices.card)
        App.setTemplateDigits(g, choices.digits)
        App.setTemplateLight(g, choices.light)
        App.setTemplateRoutine(g, choices.routine)
        App.setTemplateEndsAt(g, choices.endsAt)
        if (add) {
            App.currentGroup = g
            App.addTimer(g)
        }
    }
    function save(start) {
        const g = groupIndex
        let r = row
        // A routine or an end time is set before starting, since setting one
        // starts over.
        if (isNew)
            r = App.addCustomTimer(g, name, ms, animation, repeat, sound, start && !routineJson && endsAt < 0)
        else
            App.editTimer(g, row, name, ms, animation, repeat, sound)
        if (r < 0)
            return
        App.setTimerRoutine(g, r, routineJson)
        App.setTimerEndsAt(g, r, endsAt)
        App.setTimerChime(g, r, chime)
        App.setTimerProgress(g, r, progress)
        App.setTimerCard(g, r, card)
        App.setTimerDigits(g, r, digits)
        App.setTimerColor(g, r, color)
        App.setTimerColorParts(g, r, parts ? JSON.stringify(parts) : "")
        App.setTimerLight(g, r, light)
        if (start && (routineJson || endsAt >= 0))
            App.toggle(g, r)
    }
}
