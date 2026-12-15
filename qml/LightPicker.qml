import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import io.github.budsft.vaemur

// A dropdown of ring lights with a tiny card lit that way.
RowLayout {
    id: lp

    property string value: "inherit"
    /// What "Default" resolves to, shown in its label and in the preview.
    property string inheritsFrom: Ui.settings.ring_light
    property color accent: Ui.accent
    readonly property var options: [{ key: "inherit", name: "Default (" + Util.ringLight(inheritsFrom).name + ")" }]
        .concat(Util.ringLights)
    spacing: 10

    QQC2.ComboBox {
        Layout.fillWidth: true
        model: lp.options
        textRole: "name"
        valueRole: "key"
        Component.onCompleted: currentIndex = Math.max(0, indexOfValue(lp.value))
        onActivated: lp.value = currentValue
    }
    CardSample {
        Layout.preferredWidth: 46
        Layout.preferredHeight: 48
        accent: lp.accent
        light: Util.resolveLight(lp.value, "inherit", lp.inheritsFrom)
    }
}
