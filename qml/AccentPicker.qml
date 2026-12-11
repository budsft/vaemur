import QtQuick
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami
import io.github.budsft.vaemur

// Color swatches. `value` is "#rrggbb", "none" (no color: a neutral gray
// that follows the theme) or, with allowInherit, "inherit" (the group's).
Flow {
    id: cp
    property string value: Util.accents[0]
    /// Offer "No color".
    property bool allowNone: false
    /// Offer "Group" first: whatever color the group has, drawn in
    /// `inheritColor`.
    property bool allowInherit: false
    property color inheritColor: Ui.accent
    spacing: 8
    // Room for the selection ring, which reaches 3 px past a swatch.
    padding: 4

    readonly property var choices: (allowInherit ? ["inherit"] : []).concat(allowNone ? ["none"] : [], Util.accents)

    Repeater {
        model: cp.choices
        delegate: Rectangle {
            id: swatch
            required property string modelData
            readonly property bool inherit: modelData === "inherit"
            readonly property bool none: modelData === "none"
            readonly property bool selected: cp.value.toLowerCase() === modelData
            readonly property color shown: inherit ? cp.inheritColor : Ui.accentColor(modelData)
            width: inherit ? groupLabel.implicitWidth + 34 : 28
            height: 28
            radius: 14
            color: inherit ? Qt.alpha(shown, 0.16) : shown
            border.width: selected ? 3 : (none ? 1 : 0)
            border.color: none && !selected ? Qt.alpha(Kirigami.Theme.textColor, 0.25) : Kirigami.Theme.backgroundColor

            // "Group": a dot of the group's color and the word.
            Rectangle {
                visible: swatch.inherit
                x: 9
                anchors.verticalCenter: parent.verticalCenter
                width: 12
                height: 12
                radius: 6
                color: swatch.shown
            }
            Text {
                id: groupLabel
                visible: swatch.inherit
                x: 26
                anchors.verticalCenter: parent.verticalCenter
                text: "Group"
                color: Kirigami.Theme.textColor
                font.pixelSize: 12
                font.weight: swatch.selected ? Font.DemiBold : Font.Normal
            }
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
            QQC2.ToolTip.visible: (swatch.inherit || swatch.none) && hover.hovered
            QQC2.ToolTip.delay: 500
            QQC2.ToolTip.text: swatch.inherit ? "The group's color" : "No color: plain gray, in step with the theme"
            Accessible.role: Accessible.RadioButton
            Accessible.name: swatch.inherit ? "Group color" : swatch.none ? "No color" : modelData
        }
    }
}
