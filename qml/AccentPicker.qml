import QtQuick
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami
import io.github.budsft.vaemur

// Color swatches. `value` is "#rrggbb" or "none" (no color: a neutral gray
// that follows the theme).
Flow {
    id: cp
    property string value: Util.accents[0]
    /// Offer "No color".
    property bool allowNone: false
    spacing: 8
    // Room for the selection ring, which reaches 3 px past a swatch.
    padding: 4

    readonly property var choices: (allowNone ? ["none"] : []).concat(Util.accents)

    Repeater {
        model: cp.choices
        delegate: Rectangle {
            id: swatch
            required property string modelData
            readonly property bool none: modelData === "none"
            readonly property bool selected: cp.value.toLowerCase() === modelData
            readonly property color shown: Ui.accentColor(modelData)
            width: 28
            height: 28
            radius: 14
            color: shown
            border.width: selected ? 3 : (none ? 1 : 0)
            border.color: none && !selected ? Qt.alpha(Kirigami.Theme.textColor, 0.25) : Kirigami.Theme.backgroundColor

            // "No color": a slash through the gray.
            Rectangle {
                visible: swatch.none
                anchors.centerIn: parent
                width: 2
                height: parent.height - 10
                radius: 1
                rotation: 45
                color: Util.ink(swatch.shown)
                opacity: 0.55
            }
            // The selection ring, just outside.
            Rectangle {
                anchors.centerIn: parent
                width: parent.width + 6
                height: parent.height + 6
                radius: height / 2
                color: "transparent"
                border.width: swatch.selected ? 2 : 0
                border.color: swatch.shown
            }
            HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
            TapHandler { onTapped: cp.value = swatch.modelData }
            QQC2.ToolTip.visible: swatch.none && hover.hovered
            QQC2.ToolTip.delay: 500
            QQC2.ToolTip.text: "No color: plain gray, in step with the theme"
            Accessible.role: Accessible.RadioButton
            Accessible.name: swatch.none ? "No color" : modelData
        }
    }
}
