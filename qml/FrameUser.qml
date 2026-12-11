import QtQuick
import io.github.budsft.vaemur

// Asks FrameClock for frames while `active` is true (an animated progress
// style or card look that is running and on screen).
QtObject {
    id: user

    property bool active: false
    property bool registered: false

    function sync(want) {
        if (want === registered)
            return
        FrameClock.users += want ? 1 : -1
        registered = want
    }
    onActiveChanged: sync(active)
    Component.onCompleted: sync(active)
    Component.onDestruction: sync(false)
}
