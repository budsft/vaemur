import QtQuick
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami
import io.github.budsft.vaemur

// A timer in the Regular (grid) view.
TimerItem {
    id: card

    readonly property real s: Ui.cardScale
    readonly property bool hovered: hover.hovered
    dialItem: dial
    z: dial.animating ? 2 : 0

    function openMenu() {
        menuComponent.createObject(card, { timer: card }).popup()
    }

    HoverHandler { id: hover }

    Rectangle {
        id: bg
        anchors.fill: parent
        anchors.margins: 6
        radius: 20 * card.s
        color: Qt.alpha(Kirigami.Theme.textColor, card.hovered ? 0.065 : 0.04)
        border.width: card.finished ? 1.5 : 1
        border.color: card.finished ? Ui.accent : Qt.alpha(Kirigami.Theme.textColor, card.hovered ? 0.12 : 0.06)
        Behavior on color { ColorAnimation { duration: 120 } }

        TapHandler {
            acceptedButtons: Qt.RightButton
            onTapped: card.openMenu()
        }

        // header
        Item {
            id: header
            x: 14 * card.s
            y: 10 * card.s
            width: parent.width - 2 * x
            height: 26 * card.s

            Text {
                anchors.left: parent.left
                anchors.right: menuButton.left
                anchors.verticalCenter: parent.verticalCenter
                text: card.displayLabel
                elide: Text.ElideRight
                color: Kirigami.Theme.textColor
                font.pixelSize: 13.5 * card.s
                font.weight: Font.DemiBold
            }
            IconButton {
                id: menuButton
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                size: 26 * card.s
                icon: "overflow-menu"
                tip: "More"
                opacity: card.hovered ? 1 : 0
                visible: opacity > 0
                Behavior on opacity { NumberAnimation { duration: 140 } }
                onClicked: card.openMenu()
            }
        }

        Dial {
            id: dial
            readonly property real room: Math.min(bg.width - 28 * card.s, bg.height - header.height - controls.height - 40 * card.s)
            width: Math.max(40, room)
            height: width
            anchors.horizontalCenter: parent.horizontalCenter
            y: header.y + header.height + (bg.height - header.y - header.height - controls.height - 12 * card.s - height) / 2
            fraction: card.fraction
            running: card.running
            finished: card.finished
            timeText: card.timeText
            subtitle: card.subtitle

            TapHandler { onTapped: card.primary() }
            HoverHandler { cursorShape: Qt.PointingHandCursor }
        }

        Row {
            id: controls
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 12 * card.s
            spacing: 10 * card.s
            height: 42 * card.s

            IconButton {
                anchors.verticalCenter: parent.verticalCenter
                size: 32 * card.s
                icon: "edit-undo"
                tip: "Reset"
                opacity: card.hovered && !card.idle && !card.finished ? 1 : 0
                enabled: opacity > 0
                Behavior on opacity { NumberAnimation { duration: 140 } }
                onClicked: card.reset()
            }
            IconButton {
                anchors.verticalCenter: parent.verticalCenter
                size: 42 * card.s
                fill: Ui.accent
                iconColor: "white"
                icon: card.finished ? "dialog-ok-apply" : card.running ? "media-playback-pause" : "media-playback-start"
                tip: card.finished ? "Dismiss" : card.running ? "Pause" : "Start"
                onClicked: card.primary()
            }
            IconButton {
                anchors.verticalCenter: parent.verticalCenter
                size: 32 * card.s
                icon: "list-add"
                tip: card.finished ? "Snooze 1 minute" : "Add 1 minute"
                opacity: card.hovered || card.finished ? 1 : 0
                enabled: opacity > 0
                Behavior on opacity { NumberAnimation { duration: 140 } }
                onClicked: card.addMinute()
            }
        }
    }

    Component {
        id: menuComponent
        TimerMenu {}
    }
}
