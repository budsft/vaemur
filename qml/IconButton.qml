import QtQuick
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami

// A light round icon button (lighter than a full QQC2 button).
Item {
    id: btn

    property string icon
    property color iconColor: Kirigami.Theme.textColor
    property color fill: "transparent"
    property real size: 32
    property real iconSize: Math.round(size * 0.52)
    property string tip
    readonly property bool hovered: hoverHandler.hovered
    readonly property bool pressed: tap.pressed

    signal clicked()
    signal rightClicked()
    signal pressAndHold()

    implicitWidth: size
    implicitHeight: size
    activeFocusOnTab: true

    Keys.onSpacePressed: clicked()
    Keys.onReturnPressed: clicked()

    Rectangle {
        anchors.fill: parent
        radius: height / 2
        color: btn.fill.a > 0
            ? (btn.hovered ? Qt.lighter(btn.fill, 1.12) : btn.fill)
            : (btn.hovered ? Qt.alpha(Kirigami.Theme.textColor, 0.09) : "transparent")
        border.width: btn.activeFocus ? 2 : 0
        border.color: Kirigami.Theme.focusColor
        scale: tap.pressed ? 0.9 : 1
        Behavior on scale { NumberAnimation { duration: 90 } }
    }

    Kirigami.Icon {
        anchors.centerIn: parent
        width: btn.iconSize
        height: btn.iconSize
        source: btn.icon
        isMask: true
        color: btn.iconColor
    }

    HoverHandler {
        id: hoverHandler
        cursorShape: Qt.PointingHandCursor
    }

    TapHandler {
        id: tap
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        gesturePolicy: TapHandler.WithinBounds
        onTapped: (point, button) => button === Qt.RightButton ? btn.rightClicked() : btn.clicked()
        onLongPressed: btn.pressAndHold()
    }

    QQC2.ToolTip.visible: tip.length > 0 && hovered
    QQC2.ToolTip.delay: 700
    QQC2.ToolTip.text: tip
    Accessible.role: Accessible.Button
    Accessible.name: tip
}
