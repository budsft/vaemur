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

    // Digits in motion (TimeText) share one beat, a frame of the display at
    // a time and only while any move, so every timer's digits move in the
    // same frames. It adds up the display's own frame times rather than
    // reading the wall clock, whose jitter against the frames shows as
    // stutter. (A plain 30 Hz timer was cheaper, but out of step with the
    // display: rolling digits visibly hopped.)
    /// Digit slots moving now (each TimeText slot counts itself in).
    property int movers: 0
    /// Seconds of motion so far; moves only while digits do.
    property real beat: 0
    readonly property FrameAnimation beater: FrameAnimation {
        running: clock.movers > 0
        // A stall (a busy moment, a hidden window) must not skip the motion.
        onTriggered: clock.beat += Math.min(frameTime, 0.05)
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
