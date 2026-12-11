import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import io.github.budsft.vaemur

// A dropdown of progress styles with a live preview dial.
RowLayout {
    id: pp

    property string value: "inherit"
    property bool allowInherit: true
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
    }

    Dial {
        Layout.preferredWidth: 46
        Layout.preferredHeight: 46
        showText: false
        thickness: 4
        fraction: 0.72
        running: true
        progressStyle: Util.resolveProgress(pp.value, "inherit", pp.inheritsFrom, pp.shuffle)
    }
}
