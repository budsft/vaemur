import QtQuick
import QtQuick.Window
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami

// The hidden chrome of the frameless window: a close button that appears
// near the top-right corner, a drag pill that appears along the top edge,
// and invisible resize edges.
Item {
    id: chrome

    required property Window window
    required property HoverHandler hover
    property bool mini: false
    property real radius: 18

    signal closeRequested()

    readonly property point pos: hover.point.position
    readonly property bool nearTop: hover.hovered && pos.y < (mini ? height : 36)
    readonly property bool nearClose: hover.hovered && pos.x > width - 72 && pos.y < (mini ? height : 48)

    // -- drag pill -----------------------------------------------------------
    MouseArea {
        id: pillArea
        width: chrome.mini ? 70 : 140
        height: chrome.mini ? 14 : 22
        anchors.horizontalCenter: parent.horizontalCenter
        y: chrome.mini ? 1 : 0
        hoverEnabled: true
        cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
        onPressed: chrome.window.startSystemMove()

        Rectangle {
            anchors.centerIn: parent
            width: pillArea.containsMouse ? 56 : 40
            height: 5
            radius: 2.5
            color: Kirigami.Theme.textColor
            opacity: pillArea.containsMouse ? 0.55 : (chrome.nearTop ? 0.28 : 0)
            Behavior on opacity { NumberAnimation { duration: 160 } }
            Behavior on width { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
        }
    }

    // -- close button --------------------------------------------------------
    Rectangle {
        id: closeButton
        width: 22
        height: 22
        radius: 11
        x: chrome.mini ? chrome.width - 46 : chrome.width - 30
        y: chrome.mini ? 4 : 6
        opacity: chrome.nearClose || closeArea.containsMouse ? 1 : 0
        visible: opacity > 0
        color: closeArea.containsMouse ? "#e5484d" : Qt.alpha(Kirigami.Theme.textColor, 0.1)
        Behavior on opacity { NumberAnimation { duration: 160 } }
        Behavior on color { ColorAnimation { duration: 120 } }

        Kirigami.Icon {
            anchors.centerIn: parent
            width: 14
            height: 14
            source: "window-close-symbolic"
            isMask: true
            color: closeArea.containsMouse ? "white" : Kirigami.Theme.textColor
        }

        MouseArea {
            id: closeArea
            anchors.fill: parent
            anchors.margins: -4
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: chrome.closeRequested()
        }

        QQC2.ToolTip.visible: closeArea.containsMouse
        QQC2.ToolTip.delay: 900
        QQC2.ToolTip.text: "Close (timers keep running)"
        Accessible.role: Accessible.Button
        Accessible.name: "Close"
    }

    // -- resize edges --------------------------------------------------------
    component Edge: MouseArea {
        property int edges: 0
        hoverEnabled: true
        enabled: !chrome.mini
        acceptedButtons: Qt.LeftButton
        onPressed: chrome.window.startSystemResize(edges)
    }

    readonly property int edge: 5
    readonly property int corner: 16

    Edge { edges: Qt.LeftEdge; cursorShape: Qt.SizeHorCursor
        x: 0; y: chrome.corner; width: chrome.edge; height: chrome.height - 2 * chrome.corner }
    Edge { edges: Qt.RightEdge; cursorShape: Qt.SizeHorCursor
        x: chrome.width - chrome.edge; y: chrome.corner; width: chrome.edge; height: chrome.height - 2 * chrome.corner }
    Edge { edges: Qt.TopEdge; cursorShape: Qt.SizeVerCursor
        x: chrome.corner; y: 0; width: (chrome.width - pillArea.width) / 2 - chrome.corner; height: 3 }
    Edge { edges: Qt.TopEdge; cursorShape: Qt.SizeVerCursor
        x: pillArea.x + pillArea.width; y: 0; width: (chrome.width - pillArea.width) / 2 - chrome.corner - 40; height: 3 }
    Edge { edges: Qt.BottomEdge; cursorShape: Qt.SizeVerCursor
        x: chrome.corner; y: chrome.height - chrome.edge; width: chrome.width - 2 * chrome.corner; height: chrome.edge }
    Edge { edges: Qt.TopEdge | Qt.LeftEdge; cursorShape: Qt.SizeFDiagCursor
        x: 0; y: 0; width: chrome.corner; height: chrome.corner * 0.6 }
    Edge { edges: Qt.TopEdge | Qt.RightEdge; cursorShape: Qt.SizeBDiagCursor
        x: chrome.width - 8; y: 0; width: 8; height: 8 }
    Edge { edges: Qt.BottomEdge | Qt.LeftEdge; cursorShape: Qt.SizeBDiagCursor
        x: 0; y: chrome.height - chrome.corner; width: chrome.corner; height: chrome.corner }
    Edge { edges: Qt.BottomEdge | Qt.RightEdge; cursorShape: Qt.SizeFDiagCursor
        x: chrome.width - chrome.corner; y: chrome.height - chrome.corner; width: chrome.corner; height: chrome.corner }
}
