import QtQuick
import org.kde.kirigami as Kirigami
import io.github.budsft.vaemur

// A setting on one line, what it is and what it's set to; a press opens
// its choices.
Item {
    id: line

    property string label
    /// The chosen key, one of `options` ([{key, name}]).
    property string value
    property var options: []
    property color accent: Ui.accent
    signal picked(string key)

    implicitHeight: 42
    activeFocusOnTab: true
    Keys.onSpacePressed: list.open()
    Keys.onReturnPressed: list.open()

    Rectangle {
        width: parent.width
        height: 1
        color: Qt.alpha(Kirigami.Theme.textColor, 0.09)
    }
    Rectangle {
        anchors.fill: parent
        anchors.leftMargin: -10
        anchors.rightMargin: -10
        anchors.topMargin: 4
        anchors.bottomMargin: 3
        radius: 10
        color: hover.hovered || line.activeFocus || list.opened ? Qt.alpha(Kirigami.Theme.textColor, 0.06) : "transparent"
    }
    Text {
        id: title
        anchors.verticalCenter: parent.verticalCenter
        text: line.label
        color: Kirigami.Theme.textColor
        font.pixelSize: 13
    }
    Text {
        anchors.left: title.right
        anchors.leftMargin: 14
        anchors.right: arrow.left
        anchors.rightMargin: 5
        anchors.verticalCenter: parent.verticalCenter
        horizontalAlignment: Text.AlignRight
        elide: Text.ElideRight
        text: (line.options.find(o => o.key === line.value) || { name: "" }).name
        color: Kirigami.Theme.textColor
        opacity: 0.6
        font.pixelSize: 13
    }
    Kirigami.Icon {
        id: arrow
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        width: 14
        height: 14
        source: "arrow-down"
        isMask: true
        color: Kirigami.Theme.textColor
        opacity: 0.6
    }
    HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
    TapHandler { onTapped: list.open() }
    PickList {
        id: list
        x: line.width - width + 10
        y: line.height
        options: line.options
        value: line.value
        accent: line.accent
        onPicked: key => line.picked(key)
    }
    Accessible.role: Accessible.ComboBox
    Accessible.name: label
}
