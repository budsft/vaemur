pragma Singleton
import QtQuick

// The only ticking thing in Vaemur. It runs once a second, and only while
// something on screen needs it. Ticks are aligned to the soonest timer's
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
