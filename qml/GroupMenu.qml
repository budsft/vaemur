import QtQuick
import QtQuick.Controls as QQC2
import io.github.budsft.vaemur

// Context menu for a group tab or sidebar row.
QQC2.Menu {
    id: menu
    required property int groupIndex
    readonly property var g: Ui.groups[groupIndex] || Ui.fallbackGroup
    onClosed: destroy()

    QQC2.MenuItem {
        text: "Edit group…"
        icon.name: "document-edit"
        onTriggered: Ui.editGroup(menu.groupIndex)
    }
    QQC2.MenuItem {
        text: "Edit timer template…"
        icon.name: "document-properties"
        onTriggered: Ui.editTemplate(menu.groupIndex)
    }
    QQC2.MenuSeparator {}
    QQC2.MenuItem {
        text: menu.g.running > 0 ? "Pause all" : "Start all"
        icon.name: menu.g.running > 0 ? "media-playback-pause" : "media-playback-start"
        enabled: menu.g.count > 0
        onTriggered: App.toggleAll(menu.groupIndex)
    }
    QQC2.MenuItem {
        text: Ui.sideTabs ? "Move up" : "Move left"
        icon.name: Ui.sideTabs ? "go-up" : "go-previous"
        enabled: menu.groupIndex > 0
        onTriggered: App.moveGroup(menu.groupIndex, menu.groupIndex - 1)
    }
    QQC2.MenuItem {
        text: Ui.sideTabs ? "Move down" : "Move right"
        icon.name: Ui.sideTabs ? "go-down" : "go-next"
        enabled: menu.groupIndex < Ui.groups.length - 1
        onTriggered: App.moveGroup(menu.groupIndex, menu.groupIndex + 1)
    }
    QQC2.MenuSeparator {}
    QQC2.MenuItem {
        text: "Delete group…"
        icon.name: "edit-delete"
        enabled: Ui.groups.length > 1
        onTriggered: menu.g.count > 0 ? Ui.confirmDeleteGroup(menu.groupIndex)
                                      : App.removeGroup(menu.groupIndex)
    }
}
