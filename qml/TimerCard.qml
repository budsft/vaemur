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
    z: lifted ? 3 : (dial.animating ? 2 : 0)

    function openMenu() {
        menuComponent.createObject(Ui.dragLayer || card, { timer: card }).popup()
    }

    HoverHandler { id: hover }

    // Drag a card by its body to reorder, or onto a group tab.
    TimerDrag {
        timer: card
        visual: bg
        view: card.GridView.view
        slotAt: p => {
            const g = card.GridView.view
            if (p.x < 0 || p.y < 0 || p.x >= g.width || p.y >= g.height)
                return -1
            const col = Math.min(g.columns - 1, Math.floor(p.x / g.cellWidth))
            const row = Math.floor((p.y + g.contentY - g.originY) / g.cellHeight)
            return Math.min(g.count - 1, row * g.columns + col)
        }
    }

    // Where the dragged card will land.
    Rectangle {
        anchors.fill: parent
        anchors.margins: 6
        visible: card.dragging
        radius: 20 * card.s
        color: Qt.alpha(card.accent, 0.07)
        border.width: 1.5
        border.color: Qt.alpha(card.accent, 0.45)
    }

    Rectangle {
        id: bg
        anchors.fill: parent
        anchors.margins: 6
        radius: 20 * card.s
        // Opaque (the tint the translucent fill gives over the window), so
        // a card travelling over others (dragged or moved) hides them, and
        // color changes never fade through gray.
        readonly property bool aloft: card.dragging || card.lifted
        color: Qt.tint(Kirigami.Theme.backgroundColor,
                       Qt.alpha(Kirigami.Theme.textColor, card.hovered && !aloft ? 0.065 : 0.04))
        // A dark look switches everything on the card to light text.
        Kirigami.Theme.inherit: !card.darkCard
        Kirigami.Theme.colorSet: Kirigami.Theme.Complementary
        // Lifted while dragged; shrinks toward the pointer over a group tab
        // so the tab's highlight shows.
        transform: Scale {
            origin.x: card.grabOffset.x
            origin.y: card.grabOffset.y
            xScale: !card.dragging ? 1 : (bg.Drag.target ? 0.35 : 1.04)
            yScale: xScale
            Behavior on xScale { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
        }
        opacity: !card.dragging ? 1 : (bg.Drag.target ? 0.8 : 0.94)
        Behavior on color { ColorAnimation { duration: 120 } }
        Drag.active: card.dragging
        Drag.keys: ["vaemur-timer"]
        Drag.hotSpot: card.grabOffset

        // The card's look, under everything else on it.
        Loader {
            anchors.fill: parent
            active: card.shownCard !== "plain"
            sourceComponent: CardFx {
                look: card.shownCard
                color: card.lookColor
                radius: bg.radius
                level: card.fraction
                live: card.running && Ui.motion > 0
                dialX: dial.x + dial.width / 2
                dialY: dial.y + dial.height / 2
                dialR: dial.width / 2
            }
        }

        RingLight {
            anchors.fill: parent
            dial: dial
            level: card.shownLight
            radius: bg.radius
        }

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
            lit: card.shownLight !== "off"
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
            subtitleStrong: card.subtitleStrong
            breathMode: card.breathMode
            endMs: card.endMs
            spanMs: card.spanMs
            progressStyle: card.shownProgress
            digitStyle: card.shownDigits
            accent: card.ringColor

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
                fill: card.buttonColor
                iconColor: Util.ink(card.buttonColor)
                icon: card.primaryIcon
                tip: card.primaryTip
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

        // Border (and hover sheen) on top of the look.
        Rectangle {
            anchors.fill: parent
            radius: bg.radius
            color: card.hovered && card.shownCard !== "plain" && !bg.aloft ? Qt.alpha("white", 0.05) : "transparent"
            border.width: card.finished || bg.aloft ? 1.5 : 1
            border.color: card.finished || bg.aloft ? card.ringColor
                        : Qt.alpha(Kirigami.Theme.textColor, card.hovered ? 0.14 : (card.shownCard !== "plain" ? 0.1 : 0.06))
        }
    }

    Component {
        id: menuComponent
        TimerMenu {}
    }
}
