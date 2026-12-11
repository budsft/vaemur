import QtQuick
import org.kde.kirigami as Kirigami
import io.github.budsft.vaemur

// Group chips over a responsive grid of timer cards.
Item {
    id: view

    readonly property bool side: Ui.sideTabs

    GroupRail {
        id: rail
        visible: view.side
        collapsed: view.width < 600
        width: visible ? implicitWidth : 0
        anchors.left: parent.left
        anchors.top: parent.top
        anchors.bottom: parent.bottom
    }

    GroupBar {
        id: bar
        visible: !view.side
        height: visible ? implicitHeight : 0
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.topMargin: 22
    }

    GridView {
        id: grid
        anchors.top: view.side ? parent.top : bar.bottom
        anchors.topMargin: view.side ? 26 : 6
        anchors.left: rail.right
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
        // The moved timer glides to its new place, lifted a little above
        // the ones it passes; the others slide aside at the same pace.
        move: Transition {
            enabled: Ui.motion > 0
            SequentialAnimation {
                PropertyAction { property: "lifted"; value: true }
                ParallelAnimation {
                    NumberAnimation { properties: "x,y"; duration: 320; easing.type: Easing.InOutCubic }
                    SequentialAnimation {
                        NumberAnimation { property: "scale"; to: 1.05; duration: 140; easing.type: Easing.OutCubic }
                        NumberAnimation { property: "scale"; to: 1; duration: 180; easing.type: Easing.InOutCubic }
                    }
                }
                PropertyAction { property: "lifted"; value: false }
            }
        }
        displaced: Transition {
            enabled: Ui.motion > 0
            NumberAnimation { properties: "x,y"; duration: 320; easing.type: Easing.InOutCubic }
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
