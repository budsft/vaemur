import QtQuick
import org.kde.kirigami as Kirigami

// A quiet button: an icon and a word, with a fill only under the pointer.
Rectangle {
    id: button

    property string text
    property string icon
    property string tip
    signal clicked()

    implicitWidth: content.implicitWidth + 20
    implicitHeight: 28
    radius: height / 2
    opacity: enabled ? 1 : 0.4
    color: hover.hovered || activeFocus ? Qt.alpha(Kirigami.Theme.textColor, tap.pressed ? 0.14 : 0.08) : "transparent"
    Behavior on color { ColorAnimation { duration: 110 } }
    activeFocusOnTab: true
    Keys.onSpacePressed: clicked()
    Keys.onReturnPressed: clicked()

    Row {
        id: content
        anchors.centerIn: parent
        spacing: 6
        Kirigami.Icon {
            visible: button.icon.length > 0
            anchors.verticalCenter: parent.verticalCenter
            width: 14
            height: 14
            source: button.icon
            isMask: true
            color: Kirigami.Theme.textColor
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: button.text
            color: Kirigami.Theme.textColor
            font.pixelSize: 13
        }
    }
    HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
    TapHandler { id: tap; onTapped: button.clicked() }
    Tip { shown: hover.hovered; text: button.tip }
    Accessible.role: Accessible.Button
    Accessible.name: text
}
