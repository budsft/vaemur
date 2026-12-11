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
    readonly property double leftMs: running ? Math.max(0, endMs - Clock.now) : (finished ? 0 : remainingMs)
    readonly property real fraction: idle ? 1 : (spanMs > 0 ? Math.min(1, leftMs / spanMs) : 0)
    readonly property string timeText: finished
        ? "+" + Util.formatSeconds((Clock.now - finishedAt) / 1000)
        : Util.formatMs(leftMs)
    readonly property string displayLabel: label || "Timer"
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
    readonly property string subtitle: finished ? "Done"
        : running ? "ends " + Util.clockTime(endMs)
        : paused ? "Paused"
        : Util.formatDuration(durationMs)

    function toggle() { App.toggle(group, index) }
    function reset() { App.reset(group, index) }
    function addMinute() { App.addTime(group, index, 60000) }
    function dismiss() { App.dismiss(group, index) }
    function remove() { App.removeTimer(group, index) }
    function edit() { Ui.editTimer(index) }
    function openFocus() { Ui.focusTimer(index) }
    function duplicate() { App.addCustomTimer(group, label, durationMs, animation, repeat, sound, false) }
    function primary() { finished ? dismiss() : toggle() }

    function playStart() {
        if (dialItem && running)
            dialItem.startAnimation.play(animKind)
    }

    // Both roles change together; wait until all of them are applied.
    onStartSerialChanged: Qt.callLater(playStart)
    Component.onCompleted: {
        // A timer created already running (template auto-start, "Add &
        // start") gets its animation too.
        if (running && Date.now() - (endMs - durationMs) < 800)
            Qt.callLater(playStart)
    }
}
