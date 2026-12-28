import QtQuick
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami
import io.github.budsft.vaemur

// The list a setting opens into: [{key, name, category}], the chosen one
// marked. Arrow keys and Enter work too.
QQC2.Popup {
    id: pop

    property var options: []
    property string value
    property color accent: Ui.accent
    signal picked(string key)

    function pick(key) {
        pop.close()
        pop.picked(key)
    }

    width: 224
    height: Math.min(300, list.contentHeight + topPadding + bottomPadding)
    padding: 6
    margins: 10
    focus: true
    closePolicy: QQC2.Popup.CloseOnEscape | QQC2.Popup.CloseOnPressOutside
    background: Rectangle {
        radius: 14
        color: Qt.tint(Kirigami.Theme.backgroundColor, Qt.alpha(Kirigami.Theme.textColor, 0.05))
        border.width: 1
        border.color: Qt.alpha(Kirigami.Theme.textColor, 0.16)
    }
    onOpened: {
        list.currentIndex = Math.max(0, options.findIndex(o => o.key === value))
        list.positionViewAtIndex(list.currentIndex, ListView.Center)
        list.forceActiveFocus()
    }

    contentItem: ListView {
        id: list
        clip: true
        model: pop.options
        boundsBehavior: Flickable.StopAtBounds
        keyNavigationEnabled: true
        highlightMoveDuration: 0
        Keys.onReturnPressed: pop.pick(pop.options[currentIndex].key)
        Keys.onEnterPressed: pop.pick(pop.options[currentIndex].key)
        delegate: Rectangle {
            id: entry
            required property var modelData
            required property int index
            readonly property bool chosen: modelData.key === pop.value
            width: list.width
            height: 32
            radius: 9
            color: hover.hovered || (list.activeFocus && list.currentIndex === index)
                ? Qt.alpha(Kirigami.Theme.textColor, 0.08) : "transparent"
            Text {
                id: entryName
                x: 10
                anchors.verticalCenter: parent.verticalCenter
                width: Math.min(implicitWidth, parent.width - 20 - (note.implicitWidth ? note.implicitWidth + 8 : 0))
                elide: Text.ElideRight
                text: entry.modelData.name
                color: Kirigami.Theme.textColor
                font.pixelSize: 13
                font.weight: entry.chosen ? Font.DemiBold : Font.Normal
            }
            Rectangle {
                visible: entry.chosen
                anchors.left: entryName.right
                anchors.leftMargin: 8
                anchors.verticalCenter: parent.verticalCenter
                width: 6
                height: 6
                radius: 3
                color: pop.accent
            }
            Text {
                id: note
                anchors.right: parent.right
                anchors.rightMargin: 10
                anchors.verticalCenter: parent.verticalCenter
                text: entry.modelData.category || ""
                color: Kirigami.Theme.textColor
                opacity: 0.55
                font.pixelSize: 11
            }
            HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
            TapHandler { onTapped: pop.pick(entry.modelData.key) }
            Accessible.role: Accessible.ListItem
            Accessible.name: modelData.name
        }
    }
}
