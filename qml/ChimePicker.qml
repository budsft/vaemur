import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami
import io.github.budsft.vaemur

// A dropdown of chimes, grouped by style, with a preview button. Picking
// one plays it.
RowLayout {
    id: cp

    property string value: "inherit"
    property bool allowInherit: true
    /// What "Default" resolves to, shown in its label and used by preview.
    property string inheritsFrom: Ui.settings.chime
    readonly property var options: (allowInherit
        ? [{ key: "inherit", name: "Default (" + Util.chimeName(inheritsFrom) + ")", category: "" }]
        : []).concat([{ key: "random", name: "Random", category: "" }], Util.chimes)
    spacing: 6

    function preview() {
        Native.previewChime(Util.pickChime(cp.value === "inherit" ? cp.inheritsFrom : cp.value))
    }

    QQC2.ComboBox {
        id: combo
        Layout.fillWidth: true
        model: cp.options
        textRole: "name"
        valueRole: "key"
        Component.onCompleted: currentIndex = Math.max(0, indexOfValue(cp.value))
        onActivated: {
            cp.value = currentValue
            cp.preview()
        }
        delegate: QQC2.ItemDelegate {
            required property var modelData
            required property int index
            width: ListView.view ? ListView.view.width : implicitWidth
            highlighted: combo.highlightedIndex === index
            contentItem: RowLayout {
                spacing: 12
                QQC2.Label {
                    Layout.fillWidth: true
                    text: modelData.name
                    elide: Text.ElideRight
                    font.weight: modelData.key === cp.value ? Font.DemiBold : Font.Normal
                }
                QQC2.Label {
                    text: modelData.category
                    opacity: 0.55
                    font.pointSize: Kirigami.Theme.smallFont.pointSize
                }
            }
        }
    }

    IconButton {
        icon: "media-playback-start"
        tip: "Preview"
        size: 30
        onClicked: cp.preview()
    }
}
