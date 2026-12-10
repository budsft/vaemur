import QtQuick
import QtQuick.Controls as QQC2

// Context menu for a timer; created on demand and destroyed on close.
QQC2.Menu {
    id: menu
    required property TimerItem timer

    QQC2.MenuItem { text: "Edit…"; icon.name: "document-edit"; onTriggered: menu.timer.edit() }
    QQC2.MenuItem { text: "Focus"; icon.name: "zoom-fit-best"; onTriggered: menu.timer.openFocus() }
    QQC2.MenuItem { text: "Duplicate"; icon.name: "edit-copy"; onTriggered: menu.timer.duplicate() }
    QQC2.MenuItem {
        text: "Reset"
        icon.name: "edit-undo"
        enabled: !menu.timer.idle
        onTriggered: menu.timer.reset()
    }
    QQC2.MenuSeparator {}
    QQC2.MenuItem { text: "Delete"; icon.name: "edit-delete"; onTriggered: menu.timer.remove() }

    onClosed: destroy()
}
