import QtQuick
import QtQuick.Window
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami
import io.github.budsft.vaemur

// The hidden chrome of the frameless window: a close button that lights up
// the top-right corner as the pointer comes near, a drag pill that appears along the top edge,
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
    // A patch of light, with an × in it if Settings says so: it warms up as
    // the pointer comes closer and lights up the corner when it is there.
    CloseGlow {
        id: closeGlow

        readonly property bool lit: closeArea.containsMouse
        // 0 at the edge of the zone, 1 at the button.
        readonly property real closeness: chrome.nearClose
            ? Math.max(0, 1 - Math.hypot(chrome.pos.x - closeArea.x - closeArea.width / 2,
                                         chrome.pos.y - closeArea.y - closeArea.height / 2) / 90) : 0
        // The Mini pill is small, and so is its light.
        readonly property real zoom: chrome.mini ? 0.62 : 1

        tone: Ui.settings.close_glow
        mark: Ui.settings.close_mark ? 1 : 0
        // Without the ×, the light alone has to show where the button is.
        heat: lit ? 1 : (mark > 0 ? 0.3 : 0.5) * closeness
        flare: closeArea.pressed ? 1 : 0
        corner: chrome.radius / zoom
        foot: chrome.height / zoom
        area: Qt.size(width / zoom, height / zoom)
        source: Qt.point((width - chrome.width + closeArea.x + closeArea.width / 2) / zoom,
                         (closeArea.y + closeArea.height / 2) / zoom)

        anchors.right: parent.right
        anchors.top: parent.top
        width: 210 * zoom
        height: 170 * zoom
        opacity: chrome.nearClose || lit ? 1 : 0
        visible: opacity > 0.01

        // Lights up quickly, cools down slowly. The durations go by targetValue:
        // one bound to `lit` would only change after the animation has started.
        Behavior on opacity {
            id: fading
            NumberAnimation { duration: fading.targetValue > 0 ? 160 : 520; easing.type: Easing.OutQuad }
        }
        Behavior on heat {
            id: heating
            NumberAnimation { duration: heating.targetValue === 1 ? 280 : 620; easing.type: Easing.OutCubic }
        }
        Behavior on flare { NumberAnimation { duration: 120; easing.type: Easing.OutQuad } }

        // The light stirs when lit and then comes to rest, rather than
        // looping: a running animation keeps the window redrawing.
        onLitChanged: if (lit && Ui.motion > 0) {
            stir.to = drift + 1.5
            stir.restart()
        }
        NumberAnimation {
            id: stir
            target: closeGlow
            property: "drift"
            duration: 5000
            easing.type: Easing.OutCubic
        }
    }

    MouseArea {
        id: closeArea
        width: 30
        height: 30
        x: chrome.mini ? chrome.width - 50 : chrome.width - 34
        y: chrome.mini ? 0 : 2
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: chrome.closeRequested()

        QQC2.ToolTip.visible: containsMouse
        QQC2.ToolTip.delay: 900
        QQC2.ToolTip.text: "Close (timers keep running)"
        Accessible.role: Accessible.Button
        Accessible.name: "Close"
        Accessible.onPressAction: chrome.closeRequested()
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
