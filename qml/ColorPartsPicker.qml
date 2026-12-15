import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import io.github.budsft.vaemur

// What a color shows on: the ring, the button and the card look, with a
// small card wearing the choice. A timer's can also be left to its group.
RowLayout {
    id: picker

    /// {ring, button, card}, or null for the group's choice.
    property var value: null
    /// The group's choice; null when the group itself is being edited.
    property var groupParts: null
    /// The color being placed ("#rrggbb" or "none").
    property string colorKey: "none"
    /// The card look to preview it on.
    property string look: "plain"
    readonly property var shown: value || groupParts || ({ ring: true, button: true, card: true })
    readonly property bool colored: colorKey !== "none"

    readonly property color ringColor: Ui.partColor(colorKey, shown, "ring")
    readonly property color buttonColor: Ui.partColor(colorKey, shown, "button")
    readonly property color lookColor: colored && shown.card ? colorKey : Ui.neutralLook

    function choose(part, on) {
        const parts = { ring: shown.ring, button: shown.button, card: shown.card }
        parts[part] = on
        value = parts
    }

    spacing: 18

    ColumnLayout {
        spacing: 2
        enabled: picker.colored
        QQC2.CheckBox {
            visible: picker.groupParts !== null
            text: "Same as group"
            checked: picker.value === null
            onToggled: picker.value = checked ? null
                : { ring: picker.shown.ring, button: picker.shown.button, card: picker.shown.card }
        }
        QQC2.CheckBox {
            text: "Ring"
            checked: picker.shown.ring
            onToggled: picker.choose("ring", checked)
        }
        QQC2.CheckBox {
            text: "Button"
            checked: picker.shown.button
            onToggled: picker.choose("button", checked)
        }
        QQC2.CheckBox {
            text: "Card look"
            checked: picker.shown.card
            onToggled: picker.choose("card", checked)
        }
    }
    CardSample {
        Layout.preferredWidth: 92
        Layout.preferredHeight: 108
        // A plain card has nothing to color; Glass shows the choice.
        look: picker.look === "plain" && picker.colored && picker.shown.card ? "glass" : picker.look
        ringColor: picker.ringColor
        buttonColor: picker.buttonColor
        lookColor: picker.lookColor
    }
}
