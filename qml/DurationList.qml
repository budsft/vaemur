import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami
import io.github.budsft.vaemur

// Settings › Presets › Durations: the one-tap times under the duration
// wheels. Remove one with its ×, add one by typing it.
Column {
    id: list

    readonly property var durations: Ui.settings.durations || []
    spacing: 10

    function store(arr) {
        Ui.setSetting("durations", JSON.stringify(arr))
    }
    function addTyped() {
        const ms = Util.parseDuration(field.text)
        if (ms < 1000)
            return
        store(durations.concat([Math.round(ms / 1000)]))
        field.text = ""
    }

    QQC2.Label {
        width: parent.width
        wrapMode: Text.Wrap
        opacity: 0.7
        text: "One tap under the duration wheels when adding or editing a timer. The editor's last chip keeps the time it shows."
    }

    Flow {
        width: parent.width
        spacing: 6
        Repeater {
            model: list.durations
            delegate: Rectangle {
                id: chip
                required property int modelData
                required property int index
                width: chipRow.implicitWidth + 16
                height: 30
                radius: 15
                color: Qt.alpha(Kirigami.Theme.textColor, 0.06)
                border.width: 1
                border.color: Qt.alpha(Kirigami.Theme.textColor, 0.1)
                Row {
                    id: chipRow
                    anchors.centerIn: parent
                    anchors.horizontalCenterOffset: 3
                    spacing: 2
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: Util.formatDuration(chip.modelData * 1000)
                        color: Kirigami.Theme.textColor
                        font.pixelSize: 12
                    }
                    IconButton {
                        anchors.verticalCenter: parent.verticalCenter
                        size: 22
                        icon: "edit-delete-remove"
                        tip: "Remove"
                        onClicked: {
                            const arr = list.durations.slice()
                            arr.splice(chip.index, 1)
                            list.store(arr)
                        }
                    }
                }
            }
        }
    }

    RowLayout {
        width: parent.width
        spacing: 6
        QQC2.TextField {
            id: field
            Layout.preferredWidth: 180
            placeholderText: "Add: 45s, 2:30, 1h…"
            readonly property double parsed: Util.parseDuration(text)
            color: !text.length || parsed >= 1000 ? Kirigami.Theme.textColor : Kirigami.Theme.negativeTextColor
            onAccepted: list.addTyped()
        }
        QQC2.Button {
            text: "Add"
            icon.name: "list-add"
            enabled: field.parsed >= 1000 && list.durations.length < 24
            onClicked: list.addTyped()
        }
        Item { Layout.fillWidth: true }
        QQC2.Button {
            text: "Reset"
            icon.name: "edit-undo"
            flat: true
            onClicked: Ui.setSetting("reset_durations", "")
            QQC2.ToolTip.visible: hovered
            QQC2.ToolTip.delay: 400
            QQC2.ToolTip.text: "Back to 10 s, 30 s, 1, 3, 5, 10, 15, 25, 45 min and 1 h"
        }
    }
}
