import QtQuick
import io.github.budsft.vaemur

// An animated effect's own clock. While `active` (its timer runs and it is
// on screen) it asks FrameClock for frames and `time` advances; otherwise
// `time` holds still, and on resuming it carries on from exactly where it
// stopped, so an effect never jumps or fast-forwards.
QtObject {
    id: user

    property bool active: false
    /// Seconds the effect shows while it has never moved.
    property real start: 2.4
    property real held: start
    property real offset: 0
    readonly property real time: active ? FrameClock.time - offset : held

    property bool registered: false
    function sync(want) {
        if (want === registered)
            return
        FrameClock.users += want ? 1 : -1
        registered = want
    }
    onActiveChanged: {
        const now = FrameClock.now()
        if (active)
            offset = now - held
        else
            held = now - offset
        sync(active)
    }
    Component.onCompleted: {
        if (active)
            offset = FrameClock.now() - held
        sync(active)
    }
    Component.onDestruction: sync(false)
}
