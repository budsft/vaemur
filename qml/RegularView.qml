import QtQuick
import org.kde.kirigami as Kirigami
import io.github.budsft.vaemur

// Group chips over a responsive grid of timer cards.
Item {
    id: view

    GroupBar {
        id: bar
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
    }

    GridView {
        id: grid
        anchors.top: bar.bottom
        anchors.topMargin: 6
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.leftMargin: 10
        anchors.rightMargin: 10
        bottomMargin: 76
        clip: true
        model: App
        boundsBehavior: Flickable.StopAtBounds
        keyNavigationEnabled: true
        focus: true

        readonly property real base: 196 * Ui.cardScale
        readonly property int columns: Math.max(1, Math.floor(width / base))
        cellWidth: Math.floor(width / columns)
        cellHeight: Math.round(cellWidth * 1.24)

        delegate: TimerCard {
            width: grid.cellWidth
            height: grid.cellHeight
        }

        add: Transition {
            enabled: Ui.motion > 0
            NumberAnimation { property: "scale"; from: 0.85; to: 1; duration: 220; easing.type: Easing.OutBack }
            NumberAnimation { property: "opacity"; from: 0; to: 1; duration: 160 }
        }
        remove: Transition {
            enabled: Ui.motion > 0
            NumberAnimation { property: "scale"; to: 0.85; duration: 150 }
            NumberAnimation { property: "opacity"; to: 0; duration: 150 }
        }
        displaced: Transition {
            enabled: Ui.motion > 0
            NumberAnimation { properties: "x,y"; duration: 220; easing.type: Easing.OutCubic }
        }

        Keys.onSpacePressed: if (currentItem) currentItem.primary()
        Keys.onDeletePressed: if (currentItem) currentItem.remove()
        Keys.onReturnPressed: if (currentItem) currentItem.edit()
    }

    EmptyState {
        anchors.centerIn: grid
        visible: grid.count === 0
    }

    AddButton {
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.margins: 18
    }
}
