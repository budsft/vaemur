import QtQuick
import org.kde.kirigami as Kirigami
import io.github.budsft.vaemur

// A timer in the Compact (list) view.
TimerItem {
    id: row

    readonly property real s: Ui.cardScale
    readonly property bool hovered: hover.hovered
    dialItem: dial
    height: 64 * s
    z: lifted ? 3 : (dial.animating ? 2 : 0)

    HoverHandler { id: hover }

    // Drag a row to reorder, or onto a group tab.
    TimerDrag {
        timer: row
        visual: bg
        view: row.ListView.view
        slotAt: p => {
            const l = row.ListView.view
            if (p.x < 0 || p.y < 0 || p.x >= l.width || p.y >= l.height)
                return -1
            return Math.max(0, Math.min(l.count - 1, Math.floor((p.y + l.contentY - l.originY) / row.height)))
        }
    }

    // Where the dragged row will land.
    Rectangle {
        anchors.fill: parent
        anchors.leftMargin: 8
        anchors.rightMargin: 8
        anchors.topMargin: 3
        anchors.bottomMargin: 3
        visible: row.dragging
        radius: 14 * row.s
        color: Qt.alpha(row.accent, 0.07)
        border.width: 1.5
        border.color: Qt.alpha(row.accent, 0.45)
    }

    Rectangle {
        id: bg
        anchors.fill: parent
        anchors.leftMargin: 8
        anchors.rightMargin: 8
        anchors.topMargin: 3
        anchors.bottomMargin: 3
        radius: 14 * row.s
        readonly property bool aloft: row.dragging || row.lifted
        color: Qt.tint(Kirigami.Theme.backgroundColor,
                       Qt.alpha(Kirigami.Theme.textColor, row.hovered && !aloft ? 0.06 : 0.035))
        Kirigami.Theme.inherit: !row.darkCard
        Kirigami.Theme.colorSet: Kirigami.Theme.Complementary
        transform: Scale {
            origin.x: row.grabOffset.x
            origin.y: row.grabOffset.y
            xScale: !row.dragging ? 1 : (bg.Drag.target ? 0.5 : 1.03)
            yScale: xScale
            Behavior on xScale { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
        }
        opacity: !row.dragging ? 1 : (bg.Drag.target ? 0.8 : 0.94)
        Drag.active: row.dragging
        Drag.keys: ["vaemur-timer"]
        Drag.hotSpot: row.grabOffset

        Loader {
            anchors.fill: parent
            active: row.shownCard !== "plain"
            sourceComponent: CardFx {
                look: row.shownCard
                color: row.lookColor
                radius: bg.radius
                level: row.fraction
                live: row.running && Ui.motion > 0
                dialX: dial.x + dial.width / 2
                dialY: dial.y + dial.height / 2
                dialR: dial.width / 2
            }
        }

        RingLight {
            anchors.fill: parent
            dial: dial
            level: row.shownLight
            radius: bg.radius
        }

        TapHandler {
            acceptedButtons: Qt.RightButton
            onTapped: menuComponent.createObject(Ui.dragLayer || row, { timer: row }).popup()
        }
        TapHandler {
            onDoubleTapped: row.openFocus()
        }

        Dial {
            id: dial
            lit: row.shownLight !== "off"
            x: 10 * row.s
            anchors.verticalCenter: parent.verticalCenter
            width: 42 * row.s
            height: width
            thickness: Math.max(3, 4 * row.s)
            showText: false
            fraction: row.fraction
            running: row.running
            finished: row.finished
            timeText: row.timeText
            progressStyle: row.shownProgress
            accent: row.ringColor
            breathMode: row.breathMode
            endMs: row.endMs
            spanMs: row.spanMs

            Kirigami.Icon {
                anchors.centerIn: parent
                width: parent.width * 0.42
                height: width
                isMask: true
                color: row.buttonColor
                source: row.primaryIcon
                opacity: dialHover.hovered || !row.running ? 1 : 0.0
            }
            HoverHandler { id: dialHover; cursorShape: Qt.PointingHandCursor }
            TapHandler { onTapped: row.primary() }
        }

        Column {
            anchors.left: dial.right
            anchors.leftMargin: 12 * row.s
            anchors.right: time.left
            anchors.rightMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            spacing: 1
            Text {
                width: parent.width
                text: row.displayLabel
                elide: Text.ElideRight
                color: Kirigami.Theme.textColor
                font.pixelSize: 13.5 * row.s
                font.weight: Font.DemiBold
            }
            Text {
                width: parent.width
                text: row.subtitle + (row.repeat && !row.isRoutine && !(row.endsAtTime && row.idle) ? " · repeats" : "")
                elide: Text.ElideRight
                color: row.finished || row.subtitleStrong ? row.ringColor : Kirigami.Theme.disabledTextColor
                font.weight: row.subtitleStrong ? Font.DemiBold : Font.Normal
                font.pixelSize: 11 * row.s
            }
        }

        TimeText {
            id: time
            anchors.right: actions.left
            anchors.rightMargin: 6
            anchors.verticalCenter: parent.verticalCenter
            text: dial.shownTime
            color: row.finished ? row.ringColor : Kirigami.Theme.textColor
            accent: row.ringColor
            style: row.shownDigits
            font.pixelSize: 22 * row.s
            font.weight: Font.Medium
            font.features: { "tnum": 1 }
        }

        Row {
            id: actions
            anchors.right: parent.right
            anchors.rightMargin: 6
            anchors.verticalCenter: parent.verticalCenter
            width: row.hovered ? implicitWidth : 0
            clip: true
            Behavior on width { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
            IconButton {
                size: 28 * row.s
                icon: "list-add"
                tip: "Add 1 minute"
                onClicked: row.addMinute()
            }
            IconButton {
                size: 28 * row.s
                icon: "overflow-menu"
                tip: "More"
                onClicked: menuComponent.createObject(Ui.dragLayer || row, { timer: row }).popup()
            }
        }

        Rectangle {
            anchors.fill: parent
            radius: bg.radius
            color: row.hovered && row.shownCard !== "plain" && !bg.aloft ? Qt.alpha("white", 0.05) : "transparent"
            border.width: row.finished || bg.aloft ? 1.5 : (row.shownCard !== "plain" ? 1 : 0)
            border.color: row.finished || bg.aloft ? row.ringColor : Qt.alpha(Kirigami.Theme.textColor, 0.1)
        }
    }

    Component {
        id: menuComponent
        TimerMenu {}
    }
}
