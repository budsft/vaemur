import QtQuick
import io.github.budsft.vaemur

// Model roles + everything derived from them, shared by the card, the row
// and the focus view. Only running/finished timers read Clock.now, so idle
// ones never re-evaluate on a tick.
Item {
    id: ti

    required property int index
    required property int timerId
    required property string label
    required property double durationMs
    required property int timerState
    required property double endMs
    required property double remainingMs
    required property string animKind
    required property int startSerial
    required property bool repeat
    required property double finishedAt
    required property string animation
    required property bool sound
    required property string progressStyle
    required property string cardLook
    /// The current run's length: the duration plus any time added.
    required property double spanMs
    /// A routine's steps and rounds as JSON ("" for a plain timer), and
    /// where it is in them.
    required property string routineJson
    required property int stepIndex
    required property int round
    /// A digit style, "random" or "inherit" (the template's).
    required property string digitStyle
    /// "#rrggbb", "none" or "inherit" (the group's color).
    required property string colorChoice
    /// What that color shows on as JSON, or "" (the group's choice).
    required property string colorPartsJson
    /// The time of day it ends at (a minute, local time), or -1.
    required property int endsAt
    /// "off", "soft", "bright" or "inherit" (the template's).
    required property string ringLight

    property Dial dialItem: null
    /// Set while the timer is being dragged to a new place (TimerDrag).
    property bool dragging: false
    /// Set while the view slides this timer to a new place (Move earlier,
    /// later): it travels above the others.
    property bool lifted: false
    property point grabOffset

    readonly property int group: App.currentGroup
    readonly property bool idle: timerState === 0
    readonly property bool running: timerState === 1
    readonly property bool paused: timerState === 2
    readonly property bool finished: timerState === 3
    // Held for its start animation, or in the pause before a routine's step,
    // a run has more than its span left.
    readonly property double leftMs: running ? Math.max(0, Math.min(spanMs > 0 ? spanMs : Infinity, endMs - Clock.now))
                                             : (finished ? 0 : remainingMs)
    readonly property real fraction: idle ? 1 : (spanMs > 0 ? Math.min(1, leftMs / spanMs) : 0)
    readonly property string timeText: finished
        ? "+" + Util.formatSeconds((Clock.now - finishedAt) / 1000)
        : endsAtTime && idle ? Util.clockMinute(endsAt)
        : Util.formatMs(leftMs)
    readonly property string displayLabel: label || "Timer"
    /// The color this timer is drawn in, as stored ("#rrggbb" or "none"):
    /// its own, else its group's.
    readonly property string colorKey: colorChoice && colorChoice !== "inherit" ? colorChoice
        : (Ui.groups[group] ? Ui.groups[group].accentKey : "")
    readonly property color accent: colorKey ? Ui.accentColor(colorKey) : Ui.accent
    /// It is drawn on its card look (not in Focus), and that is a dark one.
    property bool onCard: true
    readonly property bool onDark: onCard && darkCard
    /// What that color shows on: its own choice, else its group's.
    readonly property var colorParts: colorPartsJson ? JSON.parse(colorPartsJson)
        : Ui.groups[group] ? Ui.groups[group].colorParts : null
    readonly property color ringColor: Ui.partColor(colorKey, colorParts, "ring", onDark)
    readonly property color buttonColor: Ui.partColor(colorKey, colorParts, "button", onDark)
    /// What its card look is tinted with (see Ui.neutralLook).
    readonly property color lookColor: colorKey === "none" || (colorParts && !colorParts.card) ? Ui.neutralLook : accent
    /// The card look this timer shows (Default and Random resolved).
    readonly property string shownCard: {
        const g = Ui.groups[group]
        return Util.resolveCard(cardLook, g ? g.template.card : "inherit",
                                Ui.settings.card_look, timerId * 13 + startSerial)
    }
    readonly property bool darkCard: Util.cardIsDark(shownCard)
    /// The progress style this timer shows (Default and Random resolved).
    readonly property string shownProgress: {
        const g = Ui.groups[group]
        return Util.resolveProgress(progressStyle, g ? g.template.progress : "inherit",
                                    Ui.settings.progress, timerId * 7 + startSerial)
    }
    /// The light its ring casts (Default resolved).
    readonly property string shownLight: {
        const g = Ui.groups[group]
        return Util.resolveLight(ringLight, g ? g.template.light : "inherit", Ui.settings.ring_light)
    }
    /// The digit style this timer shows (Default and Random resolved).
    readonly property string shownDigits: {
        const g = Ui.groups[group]
        return Util.resolveDigits(digitStyle, g ? g.template.digits : "inherit",
                                  Ui.settings.digits, timerId * 5 + startSerial)
    }
    readonly property var routine: routineJson.length > 0 ? JSON.parse(routineJson) : null
    readonly property bool isRoutine: routine !== null
    readonly property bool endsAtTime: endsAt >= 0
    /// What the main button does: such a timer stops rather than pauses,
    /// since its end doesn't wait.
    readonly property string primaryIcon: finished ? "dialog-ok-apply"
        : !running ? "media-playback-start" : endsAtTime ? "media-playback-stop" : "media-playback-pause"
    readonly property string primaryTip: finished ? "Dismiss" : !running ? "Start" : endsAtTime ? "Stop" : "Pause"
    readonly property string stepLabel: isRoutine ? (routine.steps[Math.min(stepIndex, routine.steps.length - 1)].label || "Step " + (stepIndex + 1)) : ""
    /// "2/4" rounds, or "2/3" steps for a routine of one round.
    readonly property string routineCounter: !isRoutine ? ""
        : (routine.rounds === 1 ? (stepIndex + 1) + "/" + routine.steps.length
                                : (round + 1) + "/" + (routine.rounds === 0 ? "∞" : routine.rounds))
    /// For the Breath shape: "in", "out", "high" (holding after a breath in),
    /// "low" (holding after a breath out), or "free" when the steps aren't
    /// breaths.
    readonly property string breathMode: {
        if (!isRoutine || !(running || paused))
            return "free"
        const kind = l => /inhale|breathe in|\bin\b/i.test(l) ? "in"
                        : /exhale|breathe out|\bout\b/i.test(l) ? "out"
                        : /hold|pause/i.test(l) ? "hold" : "other"
        const k = kind(stepLabel)
        if (k === "hold") {
            const n = routine.steps.length
            for (let i = 1; i < n; i++) {
                const before = kind(routine.steps[(stepIndex - i + n) % n].label)
                if (before === "in") return "high"
                if (before === "out") return "low"
            }
            return "high"
        }
        return k === "other" ? "free" : k
    }
    /// In the pause before a step, when that is long enough to say so.
    readonly property bool stepWaits: isRoutine && running && (stepIndex > 0 || round > 0)
        && Util.stepPause(routine) >= 2000 && endMs - Clock.now > spanMs + 60
    /// The step's name, worth showing big while a routine runs.
    readonly property bool subtitleStrong: isRoutine && (running || paused)
    readonly property string subtitle: finished ? "Done"
        : stepWaits ? "Next: " + stepLabel
        : isRoutine && running ? stepLabel + " · " + routineCounter
        : isRoutine && paused ? "Paused · " + stepLabel
        : isRoutine ? routine.steps.length + (routine.steps.length === 1 ? " step" : " steps")
                      + (routine.rounds === 0 ? " · repeats" : routine.rounds > 1 ? " × " + routine.rounds : "")
        : running ? "ends " + Util.clockTime(endMs)
        : paused ? "Paused"
        : endsAtTime ? (repeat ? "every day" : "end time")
        : Util.formatDuration(durationMs)

    function toggle() { App.toggle(group, index) }
    function reset() { App.reset(group, index) }
    function addMinute() { App.addTime(group, index, 60000) }
    function dismiss() { App.dismiss(group, index) }
    function remove() { App.removeTimer(group, index) }
    function edit() { Ui.editTimer(index) }
    function openFocus() { Ui.focusTimer(index) }
    function duplicate() {
        const r = App.addCustomTimer(group, label, durationMs, animation, repeat, sound, false)
        if (r < 0)
            return
        if (isRoutine)
            App.setTimerRoutine(group, r, routineJson)
        App.setTimerEndsAt(group, r, endsAt)
        App.setTimerColor(group, r, colorChoice)
        App.setTimerColorParts(group, r, colorPartsJson)
        App.setTimerProgress(group, r, progressStyle)
        App.setTimerCard(group, r, cardLook)
        App.setTimerDigits(group, r, digitStyle)
        App.setTimerLight(group, r, ringLight)
    }
    function primary() { finished ? dismiss() : toggle() }
    function skipStep() { App.skipStep(group, index) }

    // The timer counts from when its start animation ends, so the ring and
    // the time start full instead of part-way down.
    function playStart() {
        if (!dialItem || !running)
            return
        const ms = dialItem.startAnimation.play(animKind)
        if (ms > 0)
            App.holdStart(group, index, ms)
    }

    // Both roles change together; wait until all of them are applied.
    onStartSerialChanged: Qt.callLater(playStart)
    Component.onCompleted: {
        // A timer created already running (template auto-start, "Add &
        // start") gets its animation too, but not a routine further on.
        if (running && stepIndex === 0 && round === 0 && Date.now() - (endMs - spanMs) < 800)
            Qt.callLater(playStart)
    }
}
