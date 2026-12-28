import QtQuick
import org.kde.kirigami as Kirigami
import io.github.budsft.vaemur

// A setting on one line that opens its choices.
SettingLine {
    id: line

    /// The chosen key, one of `options` ([{key, name}]).
    property string value
    property var options: []
    property color accent: Ui.accent
    signal picked(string key)

    lit: hover.hovered || activeFocus || list.opened
    activeFocusOnTab: true
    Keys.onSpacePressed: list.open()
    Keys.onReturnPressed: list.open()

    Text {
        anchors.verticalCenter: parent.verticalCenter
        text: (line.options.find(o => o.key === line.value) || { name: "" }).name
        color: Kirigami.Theme.textColor
        opacity: 0.6
        font.pixelSize: 13
    }
    Kirigami.Icon {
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
        parent: line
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
