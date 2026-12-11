import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import io.github.budsft.vaemur

// A dropdown of card looks with a tiny live preview card.
RowLayout {
    id: cp

    property string value: "inherit"
    property bool allowInherit: true
    /// The color the preview is drawn in.
    property color accent: Ui.accent
    /// What "Default" resolves to, shown in its label and in the preview.
    property string inheritsFrom: Ui.settings.card_look
    readonly property var options: (allowInherit
        ? [{ key: "inherit", name: "Default (" + Util.cardName(inheritsFrom) + ")" }]
        : []).concat([{ key: "random", name: "Random" }], Util.cardLooks)
    property int shuffle: 0
    spacing: 10

    QQC2.ComboBox {
        Layout.fillWidth: true
        model: cp.options
        textRole: "name"
        valueRole: "key"
        Component.onCompleted: currentIndex = Math.max(0, indexOfValue(cp.value))
        onActivated: {
            cp.value = currentValue
            cp.shuffle++
        }
    }

    CardSample {
        Layout.preferredWidth: 40
        Layout.preferredHeight: 48
        showDial: false
        live: true
        accent: cp.accent
        look: Util.resolveCard(cp.value, "inherit", cp.inheritsFrom, cp.shuffle)
    }
}
