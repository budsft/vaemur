import QtQuick
import QtQuick.Controls as QQC2
import io.github.budsft.vaemur

// Context menu for a timer; created on demand and destroyed on close.
QQC2.Menu {
    id: timerMenu
    required property TimerItem timer

    QQC2.MenuItem { text: "Edit…"; icon.name: "document-edit"; onTriggered: timerMenu.timer.edit() }
    QQC2.MenuItem { text: "Focus"; icon.name: "zoom-fit-best"; onTriggered: timerMenu.timer.openFocus() }
    QQC2.MenuItem { text: "Duplicate"; icon.name: "edit-copy"; onTriggered: timerMenu.timer.duplicate() }
    QQC2.MenuItem {
        text: "Reset"
        icon.name: "edit-undo"
        enabled: !timerMenu.timer.idle
        onTriggered: timerMenu.timer.reset()
    }
    QQC2.MenuSeparator {}
    QQC2.MenuItem {
        text: "Move earlier"
        icon.name: "go-previous"
        enabled: timerMenu.timer.index > 0
        onTriggered: App.moveTimer(timerMenu.timer.group, timerMenu.timer.index, timerMenu.timer.index - 1)
    }
    QQC2.MenuItem {
        text: "Move later"
        icon.name: "go-next"
        enabled: timerMenu.timer.index < Ui.group.count - 1
        onTriggered: App.moveTimer(timerMenu.timer.group, timerMenu.timer.index, timerMenu.timer.index + 1)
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
                    const from = timerMenu.timer.group, row = timerMenu.timer.index, to = modelData
                    Qt.callLater(() => App.moveTimerToGroup(from, row, to))
                }
            }
            onObjectAdded: (i, item) => moveMenu.insertItem(i, item)
            onObjectRemoved: (i, item) => moveMenu.removeItem(item)
        }
    }
    QQC2.MenuSeparator {}
    QQC2.MenuItem { text: "Delete"; icon.name: "edit-delete"; onTriggered: timerMenu.timer.remove() }

    // Later: a submenu item's triggered handler runs after the menu closes.
    onClosed: Qt.callLater(timerMenu.destroy)
}
