import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import io.github.budsft.vaemur

// What a color shows on: the ring, the button and the card look, with a
// small card wearing the choice.
RowLayout {
    id: picker

    /// {ring, button, card}
    property var value: ({ ring: true, button: true, card: true })
    /// The color being placed ("#rrggbb" or "none").
    property string colorKey: "none"
    /// The card look to preview it on.
    property string look: "plain"
    readonly property bool colored: colorKey !== "none"

    readonly property color ringColor: Ui.partColor(colorKey, value, "ring")
    readonly property color buttonColor: Ui.partColor(colorKey, value, "button")
    readonly property color lookColor: colored && value.card ? colorKey : Ui.neutralLook

    function choose(part, on) {
        const parts = { ring: value.ring, button: value.button, card: value.card }
        parts[part] = on
        value = parts
    }

    spacing: 18

    ColumnLayout {
        spacing: 2
        enabled: picker.colored
        QQC2.CheckBox {
            text: "Ring"
            checked: picker.value.ring
            onToggled: picker.choose("ring", checked)
        }
        QQC2.CheckBox {
            text: "Button"
            checked: picker.value.button
            onToggled: picker.choose("button", checked)
        }
        QQC2.CheckBox {
            text: "Card look"
            checked: picker.value.card
            onToggled: picker.choose("card", checked)
        }
    }
    CardSample {
        Layout.preferredWidth: 92
        Layout.preferredHeight: 108
        // A plain card has nothing to color; Glass shows the choice.
        look: picker.look === "plain" && picker.colored && picker.value.card ? "glass" : picker.look
        ringColor: picker.ringColor
        buttonColor: picker.buttonColor
        lookColor: picker.lookColor
    }
}
