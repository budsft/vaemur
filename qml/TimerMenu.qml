import QtQuick
import QtQuick.Controls as QQC2
import io.github.budsft.vaemur

// Context menu for a timer; created on demand and destroyed on close.
// Callers parent it to the window's layer (not the timer), so it never rides
// along when its timer moves.
QQC2.Menu {
    id: timerMenu
    required property TimerItem timer
    /// Where the timer is, read once on open: moves act on these.
    property int fromGroup: -1
    property int fromRow: -1
    /// A move to run once the menu has faded out, so the menu disappears
    /// first and then the timer slides to its new place.
    property var afterClose: null

    function later(f) {
        timerMenu.fromGroup = timer.group
        timerMenu.fromRow = timer.index
        timerMenu.afterClose = f
    }

    QQC2.MenuItem { text: "Edit…"; icon.name: "document-edit"; onTriggered: timerMenu.timer.edit() }
    QQC2.MenuItem { text: "Focus"; icon.name: "zoom-fit-best"; onTriggered: timerMenu.timer.openFocus() }
    QQC2.MenuItem { text: "Duplicate"; icon.name: "edit-copy"; onTriggered: timerMenu.timer.duplicate() }
    QQC2.MenuItem {
        visible: !!timerMenu.timer && timerMenu.timer.isRoutine
        height: visible ? implicitHeight : 0
        text: "Next step"
        icon.name: "media-skip-forward"
        enabled: !!timerMenu.timer && (timerMenu.timer.running || timerMenu.timer.paused)
        onTriggered: timerMenu.timer.skipStep()
    }
    QQC2.MenuItem {
        text: "Reset"
        icon.name: "edit-undo"
        enabled: !!timerMenu.timer && !timerMenu.timer.idle
        onTriggered: timerMenu.timer.reset()
    }
    QQC2.MenuSeparator {}
    QQC2.MenuItem {
        text: "Move earlier"
        icon.name: "go-previous"
        enabled: !!timerMenu.timer && timerMenu.timer.index > 0
        onTriggered: timerMenu.later(() => App.moveTimer(timerMenu.fromGroup, timerMenu.fromRow, timerMenu.fromRow - 1))
    }
    QQC2.MenuItem {
        text: "Move later"
        icon.name: "go-next"
        enabled: !!timerMenu.timer && timerMenu.timer.index < Ui.group.count - 1
        onTriggered: timerMenu.later(() => App.moveTimer(timerMenu.fromGroup, timerMenu.fromRow, timerMenu.fromRow + 1))
    }
    QQC2.Menu {
        id: moveMenu
        title: "Move to group"
        enabled: Ui.groups.length > 1
        Instantiator {
            model: Ui.groups.map((g, i) => i).filter(i => i !== App.currentGroup)
            delegate: QQC2.MenuItem {
                required property int modelData
                text: Ui.groups[modelData].name
                icon.source: Util.iconSource(Ui.groups[modelData].icon)
                icon.color: Ui.groups[modelData].accent
                onTriggered: {
                    const to = modelData
                    timerMenu.later(() => App.moveTimerToGroup(timerMenu.fromGroup, timerMenu.fromRow, to))
                }
            }
            onObjectAdded: (i, item) => moveMenu.insertItem(i, item)
            onObjectRemoved: (i, item) => moveMenu.removeItem(item)
        }
    }
    QQC2.MenuSeparator {}
    QQC2.MenuItem { text: "Delete"; icon.name: "edit-delete"; onTriggered: timerMenu.timer.remove() }

    // `closed` comes after the fade-out. Destroy later: a submenu item's
    // triggered handler can run after the menu has closed.
    onClosed: {
        const f = afterClose
        afterClose = null
        if (f)
            f()
        Qt.callLater(timerMenu.destroy)
    }
}
