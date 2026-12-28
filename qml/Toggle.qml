import QtQuick
import org.kde.kirigami as Kirigami
import io.github.budsft.vaemur

// A small switch in the accent. It only asks to change: bind `on`.
Rectangle {
    id: toggle

    property bool on: false
    property color accent: Ui.accent
    property string name
    signal toggled(bool on)

    implicitWidth: 36
    implicitHeight: 20
    radius: 10
    opacity: enabled ? 1 : 0.4
    color: on ? accent : Qt.alpha(Kirigami.Theme.textColor, 0.2)
    border.width: activeFocus ? 2 : 0
    border.color: Qt.alpha(Kirigami.Theme.textColor, 0.6)
    activeFocusOnTab: true
    Behavior on color { ColorAnimation { duration: 130 } }
    Keys.onSpacePressed: toggled(!on)

    Rectangle {
        x: toggle.on ? parent.width - width - 2 : 2
        y: 2
        width: 16
        height: 16
        radius: 8
        color: toggle.on ? Util.ink(toggle.accent) : "white"
        Behavior on x { NumberAnimation { duration: 130; easing.type: Easing.OutCubic } }
    }
    HoverHandler { cursorShape: Qt.PointingHandCursor }
    TapHandler { onTapped: toggle.toggled(!toggle.on) }
    Accessible.role: Accessible.CheckBox
    Accessible.name: name
    Accessible.checked: on
}
