import QtQuick
import org.kde.kirigami as Kirigami
import io.github.budsft.vaemur

// One timer, large. Arrow keys move between the group's timers.
Item {
    id: view
    focus: true

    readonly property int count: slots.count

    function clampRow() {
        if (count > 0 && Ui.focusRow >= count)
            Ui.focusRow = count - 1
        if (Ui.focusRow < 0)
            Ui.focusRow = 0
    }
    onCountChanged: clampRow()
    Component.onCompleted: clampRow()

    Keys.onLeftPressed: if (Ui.focusRow > 0) Ui.focusRow--
    Keys.onRightPressed: if (Ui.focusRow < count - 1) Ui.focusRow++

    IconButton {
        x: 12
        y: 2
        size: 30
        icon: "go-previous"
        tip: "Back"
        onClicked: Ui.switchView(Ui.lastFullView)
    }

    Repeater {
        id: slots
        model: App
        delegate: Item {
            id: slot
            required property int index
            required property var model
            width: view.width
            height: view.height

            Loader {
                anchors.fill: parent
                active: slot.index === Ui.focusRow
                sourceComponent: FocusTimer {
                    index: slot.index
                    timerId: slot.model.timerId
                    label: slot.model.label
                    durationMs: slot.model.durationMs
                    timerState: slot.model.timerState
                    endMs: slot.model.endMs
                    remainingMs: slot.model.remainingMs
                    animKind: slot.model.animKind
                    startSerial: slot.model.startSerial
                    repeat: slot.model.repeat
                    finishedAt: slot.model.finishedAt
                    animation: slot.model.animation
                    sound: slot.model.sound
                    progressStyle: slot.model.progressStyle
                    cardLook: slot.model.cardLook
                    spanMs: slot.model.spanMs
                    routineJson: slot.model.routineJson
                    stepIndex: slot.model.stepIndex
                    round: slot.model.round
                    digitStyle: slot.model.digitStyle
                    colorChoice: slot.model.colorChoice
                    colorPartsJson: slot.model.colorPartsJson
                    endsAt: slot.model.endsAt
                    ringLight: slot.model.ringLight
                    total: view.count
                }
            }
        }
    }

    EmptyState {
        anchors.centerIn: parent
        visible: view.count === 0
    }

    component FocusTimer: TimerItem {
        id: ft
        dialItem: dial
        onCard: false
        property int total: 1

        Column {
            id: title
            anchors.horizontalCenter: parent.horizontalCenter
            y: 6
            spacing: 2
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: ft.displayLabel
                color: Kirigami.Theme.textColor
                font.pixelSize: 17
                font.weight: Font.DemiBold
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: Ui.group.name + (ft.total > 1 ? "  ·  " + (ft.index + 1) + " of " + ft.total : "")
                color: Kirigami.Theme.disabledTextColor
                font.pixelSize: 12
            }
        }

        RingLight {
            anchors.fill: parent
            dial: dial
            level: ft.shownLight
            inOpen: true
        }

        Dial {
            id: dial
            lit: ft.shownLight !== "off"
            width: Math.max(80, Math.min(ft.width - 64, ft.height - title.height - controls.height - 60))
            height: width
            anchors.horizontalCenter: parent.horizontalCenter
            y: title.y + title.height + (ft.height - title.y - title.height - controls.height - 20 - height) / 2
            fraction: ft.fraction
            running: ft.running
            finished: ft.finished
            timeText: ft.timeText
            subtitle: ft.subtitle
            subtitleStrong: ft.subtitleStrong
            breathMode: ft.breathMode
            endMs: ft.endMs
            spanMs: ft.spanMs
            progressStyle: ft.shownProgress
            digitStyle: ft.shownDigits
            accent: ft.ringColor
            TapHandler { onTapped: ft.primary() }
        }

        IconButton {
            anchors.verticalCenter: dial.verticalCenter
            anchors.left: parent.left
            anchors.leftMargin: 8
            visible: ft.index > 0
            icon: "go-previous"
            tip: "Previous timer"
            onClicked: Ui.focusRow--
        }
        IconButton {
            anchors.verticalCenter: dial.verticalCenter
            anchors.right: parent.right
            anchors.rightMargin: 8
            visible: ft.index < ft.total - 1
            icon: "go-next"
            tip: "Next timer"
            onClicked: Ui.focusRow++
        }

        Row {
            id: controls
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 18
            spacing: 14
            IconButton {
                anchors.verticalCenter: parent.verticalCenter
                size: 38
                icon: "edit-undo"
                tip: "Reset"
                enabled: !ft.idle
                opacity: enabled ? 1 : 0.35
                onClicked: ft.reset()
            }
            IconButton {
                anchors.verticalCenter: parent.verticalCenter
                size: 56
                fill: ft.buttonColor
                iconColor: Util.ink(ft.buttonColor)
                icon: ft.primaryIcon
                tip: ft.primaryTip
                onClicked: ft.primary()
            }
            IconButton {
                anchors.verticalCenter: parent.verticalCenter
                size: 38
                icon: "list-add"
                tip: "Add 1 minute"
                onClicked: ft.addMinute()
            }
        }
    }
}
