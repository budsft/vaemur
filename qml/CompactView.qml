import QtQuick
import io.github.budsft.vaemur

// A narrow list: good as a sidebar or on a second screen.
Item {
    id: view

    GroupBar {
        id: bar
        compact: true
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
    }

    ListView {
        id: list
        anchors.top: bar.bottom
        anchors.topMargin: 6
        anchors.left: parent.left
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
