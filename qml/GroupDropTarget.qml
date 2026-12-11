import QtQuick
import io.github.budsft.vaemur

// Makes a group tab accept a dragged timer (see TimerDrag.qml).
DropArea {
    id: drop

    required property int groupIndex
    property real radius: 0
    property color accent: Ui.accent
    readonly property bool accepting: containsDrag && groupIndex !== App.currentGroup

    anchors.fill: parent
    keys: ["vaemur-timer"]

    Rectangle {
        anchors.fill: parent
        anchors.margins: -2
        radius: drop.radius + 2
        color: Qt.alpha(drop.accent, 0.18)
        border.width: 2
        border.color: drop.accent
        opacity: drop.accepting ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 120 } }
    }
}
