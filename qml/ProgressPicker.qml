import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami
import io.github.budsft.vaemur

// A dropdown of progress styles with a live preview dial.
RowLayout {
    id: pp

    property string value: "inherit"
    property bool allowInherit: true
    /// The color the preview is drawn in.
    property color accent: Ui.accent
    /// What "Default" resolves to, shown in its label and in the preview.
    property string inheritsFrom: Ui.settings.progress
    readonly property var options: (allowInherit
        ? [{ key: "inherit", name: "Default (" + Util.progressName(inheritsFrom) + ")" }]
        : []).concat([{ key: "random", name: "Random" }], Util.progressStyles)
    property int shuffle: 0
    spacing: 10

    QQC2.ComboBox {
        id: combo
        Layout.fillWidth: true
        model: pp.options
        textRole: "name"
        valueRole: "key"
        Component.onCompleted: currentIndex = Math.max(0, indexOfValue(pp.value))
        onActivated: {
            pp.value = currentValue
            pp.shuffle++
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
                    font.weight: modelData.key === pp.value ? Font.DemiBold : Font.Normal
                }
                QQC2.Label {
                    text: modelData.shape ? "Shape" : (Util.progressStyles.some(s => s.key === modelData.key) ? "Ring" : "")
                    opacity: 0.55
                    font.pointSize: Kirigami.Theme.smallFont.pointSize
                }
            }
        }
    }

    Dial {
        accent: pp.accent
        Layout.preferredWidth: 46
        Layout.preferredHeight: 46
        showText: false
        thickness: 4
        fraction: 0.72
        running: true
        progressStyle: Util.resolveProgress(pp.value, "inherit", pp.inheritsFrom, pp.shuffle)
    }
}
