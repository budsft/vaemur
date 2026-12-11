pragma Singleton
import QtQuick

// Drives the animated progress styles: `time` advances on every other frame
// (about 30 a second, in step with the display), and only while at least one
// running style is on screen. Classic rings never use it.
QtObject {
    id: fc

    /// Effects that want frames now (each registers through FrameUser).
    property int users: 0
    /// Seconds, wrapping every hour so float precision stays fine.
    property real time: 0
    readonly property double origin: Date.now()
    property int frame: 0

    function now() {
        return ((Date.now() - fc.origin) / 1000) % 3600
    }
    // Fresh the moment an effect starts, never a stale value from the last
    // time anything moved.
    onUsersChanged: fc.time = fc.now()

    readonly property FrameAnimation driver: FrameAnimation {
        running: fc.users > 0
        onTriggered: {
            fc.frame++
            if (fc.frame % 2 === 0)
                fc.time = fc.now()
        }
    }
}
