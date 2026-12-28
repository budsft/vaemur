import QtQuick
import org.kde.kirigami as Kirigami

// A few choices on one track, a thumb sliding to the chosen one.
Rectangle {
    id: segments

    /// [{key, name, hint}]
    property var options: []
    property string value
    signal picked(string key)
    readonly property int current: Math.max(0, options.findIndex(o => o.key === value))
    readonly property real cell: (width - 6) / Math.max(1, options.length)
    readonly property bool onLight: Kirigami.Theme.backgroundColor.hslLightness > 0.5

    implicitHeight: 34
    radius: height / 2
    color: Qt.alpha(Kirigami.Theme.textColor, 0.06)
    border.width: activeFocus ? 1 : 0
    border.color: Qt.alpha(Kirigami.Theme.textColor, 0.35)
    activeFocusOnTab: true
    Keys.onLeftPressed: if (current > 0) picked(options[current - 1].key)
    Keys.onRightPressed: if (current < options.length - 1) picked(options[current + 1].key)

    Rectangle {
        x: 3 + segments.current * segments.cell
        y: 3
        width: segments.cell
        height: parent.height - 6
        radius: height / 2
        color: segments.onLight ? "white" : Qt.alpha(Kirigami.Theme.textColor, 0.14)
        border.width: segments.onLight ? 1 : 0
        border.color: Qt.alpha(Kirigami.Theme.textColor, 0.09)
        Behavior on x { NumberAnimation { duration: 170; easing.type: Easing.OutCubic } }
    }
    Repeater {
        model: segments.options
        Item {
            id: option
            required property var modelData
            required property int index
            readonly property bool chosen: segments.current === index
            x: 3 + index * segments.cell
            width: segments.cell
            height: segments.height
            Text {
                anchors.centerIn: parent
                text: option.modelData.name
                color: Kirigami.Theme.textColor
                opacity: option.chosen ? 1 : hover.hovered ? 0.9 : 0.65
                font.pixelSize: 13
                font.weight: option.chosen ? Font.DemiBold : Font.Normal
            }
            HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
            TapHandler { onTapped: segments.picked(option.modelData.key) }
            Tip { shown: hover.hovered && !option.chosen; text: option.modelData.hint || "" }
            Accessible.role: Accessible.RadioButton
            Accessible.name: modelData.name
            Accessible.checked: chosen
        }
    }
}
