pragma Singleton
import QtQuick

// The only ticking thing in Vaemur. It runs once a second, and only while
// something on screen needs it (and, for a moment after each change, the
// digit motion's beat). Ticks are aligned to the soonest timer's
// sub-second phase, so its display flips exactly on the second.
QtObject {
    id: clock

    property bool active: false
    /// ms within a second that ticks should land on (soonest end time % 1000)
    property int phase: 0
    property double now: Date.now()

    function nextInterval() {
        const t = Date.now()
        const wait = ((clock.phase - (t % 1000)) + 2000) % 1000
        return wait < 15 ? wait + 1000 : wait + 5
    }

    // Digits in motion (TimeText) share one 30 Hz beat, only while any
    // move: a plain timer rather than an animation, so the window draws
    // just those frames (an animation would have it draw every one), and
    // every timer's digits move in the same frames.
    /// Digit slots moving now (each TimeText slot counts itself in).
    property int movers: 0
    /// Seconds, fresh on each beat while digits move.
    property real beat: 0
    readonly property Timer beater: Timer {
        interval: 33
        repeat: true
        running: clock.movers > 0
        onTriggered: clock.beat = Date.now() / 1000
    }

    function refresh() {
        clock.now = Date.now()
    }

    onActiveChanged: {
        clock.now = Date.now()
        if (active)
            ticker.interval = nextInterval()
    }
    onPhaseChanged: if (active) {
        ticker.interval = nextInterval()
        ticker.restart()
    }

    readonly property Timer ticker: Timer {
        running: clock.active
        repeat: false
        onTriggered: {
            clock.now = Date.now()
            interval = clock.nextInterval()
            start()
        }
    }
}
