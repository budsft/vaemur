import QtQuick
import org.kde.kirigami as Kirigami

// A setting on one line under a hairline: its name, and at the right
// whatever sets it.
Item {
    id: line

    property string label
    /// Said faintly after the name.
    property string note
    /// Lit up, as under the pointer.
    property bool lit: false
    default property alias control: slot.data

    implicitHeight: 42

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
        color: line.lit ? Qt.alpha(Kirigami.Theme.textColor, 0.06) : "transparent"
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
        anchors.leftMargin: 8
        anchors.right: slot.left
        anchors.rightMargin: 8
        anchors.verticalCenter: parent.verticalCenter
        text: line.note
        elide: Text.ElideRight
        color: Kirigami.Theme.textColor
        opacity: 0.55
        font.pixelSize: 12
    }
    Row {
        id: slot
        anchors.right: parent.right
        height: parent.height
        spacing: 6
    }
}
