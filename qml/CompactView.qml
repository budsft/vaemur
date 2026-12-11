import QtQuick
import io.github.budsft.vaemur

// A narrow list: good as a sidebar or on a second screen.
Item {
    id: view

    readonly property bool side: Ui.sideTabs

    GroupRail {
        id: rail
        visible: view.side
        collapsed: true
        width: visible ? implicitWidth : 0
        anchors.left: parent.left
        anchors.top: parent.top
        anchors.bottom: parent.bottom
    }

    GroupBar {
        id: bar
        visible: !view.side
        compact: true
        height: visible ? implicitHeight : 0
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.topMargin: 22
    }

    ListView {
        id: list
        anchors.top: view.side ? parent.top : bar.bottom
        anchors.topMargin: view.side ? 26 : 6
        anchors.left: rail.right
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        bottomMargin: 64
        clip: true
        model: App
        boundsBehavior: Flickable.StopAtBounds
        keyNavigationEnabled: true
        focus: true

        delegate: TimerRow {
            width: list.width
        }

        add: Transition {
            enabled: Ui.motion > 0
            NumberAnimation { property: "opacity"; from: 0; to: 1; duration: 180 }
        }
        displaced: Transition {
            enabled: Ui.motion > 0
            NumberAnimation { properties: "y"; duration: 200; easing.type: Easing.OutCubic }
        }

        Keys.onSpacePressed: if (currentItem) currentItem.primary()
        Keys.onDeletePressed: if (currentItem) currentItem.remove()
        Keys.onReturnPressed: if (currentItem) currentItem.edit()
    }

    EmptyState {
        anchors.centerIn: list
        visible: list.count === 0
        iconSize: 48
    }

    AddButton {
        size: 44
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.margins: 14
    }
}
