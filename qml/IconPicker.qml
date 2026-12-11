import QtQuick
import org.kde.kirigami as Kirigami
import QtQuick.Controls as QQC2
import io.github.budsft.vaemur

Flow {
    id: ip
    property string value: "general"
    property color accent: Ui.accent
    spacing: 6

    Repeater {
        model: Util.groupIcons
        delegate: Rectangle {
            required property var modelData
            readonly property bool selected: ip.value === modelData.key
            width: 40
            height: 40
            radius: 12
            color: selected ? ip.accent : (iconHover.hovered ? Qt.alpha(Kirigami.Theme.textColor, 0.1) : Qt.alpha(Kirigami.Theme.textColor, 0.04))
            Kirigami.Icon {
                anchors.centerIn: parent
                width: 22
                height: 22
                source: Util.iconSource(modelData.key)
                isMask: true
                color: parent.selected ? Util.ink(ip.accent) : ip.accent
            }
            HoverHandler { id: iconHover; cursorShape: Qt.PointingHandCursor }
            TapHandler { onTapped: ip.value = modelData.key }
            QQC2.ToolTip.visible: iconHover.hovered
            QQC2.ToolTip.text: modelData.name
            QQC2.ToolTip.delay: 400
            Accessible.role: Accessible.RadioButton
            Accessible.name: modelData.name
        }
    }
}
