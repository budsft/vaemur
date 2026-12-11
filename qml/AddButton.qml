import QtQuick
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami
import io.github.budsft.vaemur

// Floating "+": click opens the new-timer editor (filled in from the group's
// template); right-click or hold opens the template itself.
Rectangle {
    id: fab

    property real size: 52
    width: size
    height: size
    radius: size / 2
    color: hover.hovered ? Qt.lighter(Ui.accent, 1.1) : Ui.accent
    scale: tap.pressed ? 0.92 : 1
    Behavior on scale { NumberAnimation { duration: 100 } }
    Behavior on color { ColorAnimation { duration: 140 } }

    // soft shadow
    Rectangle {
        z: -1
        anchors.centerIn: parent
        width: parent.width + 10
        height: width
        radius: width / 2
        color: Ui.accent
        opacity: 0.18
    }

    Kirigami.Icon {
        anchors.centerIn: parent
        width: fab.size * 0.46
        height: width
        source: "list-add"
        isMask: true
        color: Util.ink(Ui.accent)
    }

    HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
    TapHandler {
        id: tap
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onTapped: (point, button) => button === Qt.RightButton ? Ui.editTemplate(App.currentGroup) : Ui.newTimer()
        onLongPressed: Ui.editTemplate(App.currentGroup)
    }

    QQC2.ToolTip.visible: hover.hovered
    QQC2.ToolTip.delay: 600
    QQC2.ToolTip.text: "New timer  ·  right-click for the " + Ui.group.name + " template"
    Accessible.role: Accessible.Button
    Accessible.name: "Add timer"
}
