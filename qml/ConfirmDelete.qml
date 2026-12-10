import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import io.github.budsft.vaemur

ColumnLayout {
    id: page
    required property int groupIndex
    readonly property var g: Ui.groups[groupIndex] || Ui.fallbackGroup
    signal done()
    implicitWidth: 360
    spacing: 12

    SheetHeader { title: "Delete “" + page.g.name + "”?"; icon: "edit-delete"; accent: "#ef4444" }
    QQC2.Label {
        Layout.fillWidth: true
        wrapMode: Text.Wrap
        text: page.g.count === 1 ? "Its timer will be deleted too." : "Its " + page.g.count + " timers will be deleted too."
    }
    RowLayout {
        Layout.fillWidth: true
        Item { Layout.fillWidth: true }
        QQC2.Button { text: "Cancel"; onClicked: page.done() }
        QQC2.Button {
            text: "Delete"
            icon.name: "edit-delete"
            onClicked: {
                App.removeGroup(page.groupIndex)
                page.done()
            }
        }
    }
}
