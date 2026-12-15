import QtQuick
import QtQuick.Window
import org.kde.kirigami as Kirigami
import io.github.budsft.vaemur

// A small pill that shows the soonest timer. Drag anywhere to move it.
Item {
    id: mini

    readonly property var f: Ui.featured
    readonly property bool has: f !== null && f !== undefined
    readonly property bool running: has && f.state === 1
    readonly property bool finished: has && f.state === 3
    readonly property double leftMs: !has ? 0 : (running ? Math.max(0, Math.min(f.spanMs > 0 ? f.spanMs : Infinity, f.endMs - Clock.now))
                                                       : f.remainingMs)
    readonly property color accent: Ui.partColor(has ? f.accent : Ui.group.accentKey,
                                                has ? f.colorParts : Ui.group.colorParts, "ring")
    readonly property color buttonColor: Ui.partColor(has ? f.accent : Ui.group.accentKey,
                                                     has ? f.colorParts : Ui.group.colorParts, "button")
    readonly property string startKey: has ? f.id + ":" + f.startSerial : ""

    onStartKeyChanged: {
        if (running && Date.now() - (f.endMs - (f.endsAt >= 0 ? f.spanMs : f.durationMs)) < 1000) {
            const ms = dial.startAnimation.play(f.animKind)
            if (ms > 0)
                App.holdStartId(f.id, ms)
        }
    }

    HoverHandler { id: hover }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.OpenHandCursor
        onPressed: mini.Window.window.startSystemMove()
    }

    readonly property string shownLight: Util.resolveLight(has ? f.light : "inherit", has ? f.templateLight : Ui.group.template.light,
                                                           Ui.settings.ring_light)
    RingLight {
        anchors.fill: parent
        dial: dial
        level: mini.shownLight
        radius: height / 2
    }

    Dial {
        id: dial
        lit: mini.shownLight !== "off"
        x: 14
        anchors.verticalCenter: parent.verticalCenter
        width: 58
        height: 58
        thickness: 5
        accent: mini.accent
        showText: false
        fraction: mini.has && mini.f.spanMs > 0 ? Math.min(1, mini.leftMs / mini.f.spanMs) : 1
        running: mini.running
        finished: mini.finished
        timeText: Util.formatMs(mini.leftMs)
        endMs: mini.has ? mini.f.endMs : 0
        spanMs: mini.has ? mini.f.spanMs : 0
        progressStyle: mini.has ? Util.resolveProgress(mini.f.progress, mini.f.templateProgress, Ui.settings.progress,
                                                       mini.f.id * 7 + mini.f.startSerial) : "classic"

        Kirigami.Icon {
            anchors.centerIn: parent
            width: 22
            height: 22
            isMask: true
            color: mini.buttonColor
            source: !mini.has ? "list-add"
                : mini.finished ? "dialog-ok-apply"
                : mini.running ? (mini.f.endsAt >= 0 ? "media-playback-stop" : "media-playback-pause") : "media-playback-start"
            opacity: dialHover.hovered || !mini.running ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: 120 } }
        }
        Kirigami.Icon {
            anchors.centerIn: parent
            width: 22
            height: 22
            isMask: true
            color: mini.accent
            source: Util.iconSource(mini.has ? mini.f.icon : Ui.group.icon)
            opacity: dialHover.hovered || !mini.running ? 0 : 0.9
            Behavior on opacity { NumberAnimation { duration: 120 } }
        }
        HoverHandler { id: dialHover; cursorShape: Qt.PointingHandCursor }
        TapHandler {
            onTapped: {
                if (!mini.has) {
                    const row = App.addTimer(App.currentGroup)
                    if (row >= 0 && !Ui.group.template.auto_start)
                        App.toggle(App.currentGroup, row)
                } else if (mini.finished) {
                    App.dismiss(mini.f.group, mini.f.row)
                } else {
                    App.toggle(mini.f.group, mini.f.row)
                }
            }
        }
    }

    Column {
        anchors.left: dial.right
        anchors.leftMargin: 12
        anchors.right: time.left
        anchors.rightMargin: 8
        anchors.verticalCenter: parent.verticalCenter
        spacing: 1
        Text {
            width: parent.width
            text: mini.has ? (mini.f.label || "Timer") : "Vaemur"
            elide: Text.ElideRight
            color: Kirigami.Theme.textColor
            font.pixelSize: 13
            font.weight: Font.DemiBold
        }
        Text {
            width: parent.width
            elide: Text.ElideRight
            text: !mini.has ? "Tap to start " + Util.templateText(Ui.group.template)
                : mini.finished ? "Done · tap to dismiss"
                : mini.running ? mini.f.groupName + (App.runningCount > 1 ? " · +" + (App.runningCount - 1) + " more" : "")
                : "Paused"
            color: mini.finished ? mini.accent : Kirigami.Theme.disabledTextColor
            font.pixelSize: 11
        }
    }

    TimeText {
        id: time
        anchors.right: parent.right
        anchors.rightMargin: 30
        anchors.verticalCenter: parent.verticalCenter
        visible: mini.has
        text: mini.finished ? "0:00" : Util.formatMs(mini.leftMs)
        color: mini.finished ? mini.accent : Kirigami.Theme.textColor
        accent: mini.accent
        style: Util.resolveDigits(mini.has ? mini.f.digits : "inherit", mini.has ? mini.f.templateDigits : "inherit",
                                  Ui.settings.digits, mini.has ? mini.f.id * 5 + mini.f.startSerial : 0)
        font.pixelSize: 26
        font.weight: Font.Medium
        font.features: { "tnum": 1 }
    }

    IconButton {
        anchors.right: parent.right
        anchors.rightMargin: 46
        y: 4
        size: 22
        icon: "window-restore-symbolic"
        tip: "Back to full view"
        opacity: hover.hovered ? 1 : 0
        visible: opacity > 0
        Behavior on opacity { NumberAnimation { duration: 140 } }
        onClicked: Ui.switchView(Ui.lastFullView)
    }
}
