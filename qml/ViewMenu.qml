import QtQuick
import QtQuick.Controls as QQC2
import io.github.budsft.vaemur

// View mode, timer size and tab placement.
QQC2.Menu {
    onClosed: destroy()

    Repeater {
        model: Util.viewModes
        QQC2.MenuItem {
            required property var modelData
            text: modelData.name
            icon.name: modelData.icon
            checkable: true
            checked: Ui.view === modelData.key
            onTriggered: Ui.switchView(modelData.key)
        }
    }
    QQC2.MenuSeparator {}
    Repeater {
        model: ["Small timers", "Medium timers", "Large timers"]
        QQC2.MenuItem {
            required property int index
            required property string modelData
            text: modelData
            checkable: true
            checked: Ui.settings.card_size === index
            onTriggered: Ui.setSetting("card_size", index)
        }
    }
    QQC2.MenuSeparator {}
    QQC2.MenuItem {
        text: "Groups on the left"
        icon.name: "sidebar-show-symbolic"
        checkable: true
        checked: Ui.sideTabs
        onTriggered: Ui.setSetting("tabs", checked ? "left" : "top")
    }
}
