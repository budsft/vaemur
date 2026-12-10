import QtQuick
import org.kde.kirigami as Kirigami
import io.github.budsft.vaemur

Flow {
    id: cp
    property string value: Util.accents[0]
    spacing: 8

    Repeater {
        model: Util.accents
        delegate: Rectangle {
            required property string modelData
            readonly property bool selected: cp.value.toLowerCase() === modelData
            width: 28
            height: 28
            radius: 14
            color: modelData
            border.width: selected ? 3 : 0
            border.color: Kirigami.Theme.backgroundColor
            Rectangle {
                anchors.centerIn: parent
                width: parent.width + 6
                height: width
                radius: width / 2
                color: "transparent"
                border.width: parent.selected ? 2 : 0
                border.color: parent.modelData
            }
            HoverHandler { cursorShape: Qt.PointingHandCursor }
            TapHandler { onTapped: cp.value = modelData }
            Accessible.role: Accessible.RadioButton
            Accessible.name: modelData
        }
    }
}
