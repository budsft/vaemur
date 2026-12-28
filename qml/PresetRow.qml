import QtQuick
import org.kde.kirigami as Kirigami
import io.github.budsft.vaemur

// One-tap times on a single line: the durations from Settings › Presets, or
// the next few half hours. More than fit scroll sideways.
Flickable {
    id: presets

    required property TimerDraft draft
    readonly property bool clock: draft.kind === "endsAt"
    readonly property var times: clock ? draft.soon.slice(0, Util.clock12h ? 4 : 5) : Ui.settings.durations || []
    readonly property real chipsWidth: {
        let w = 0
        for (let i = 0; i < chips.count; i++)
            w += chips.itemAt(i) ? chips.itemAt(i).width : 0
        return w
    }

    /// Minutes go without a unit: "30s", "5", "1h", "1:30".
    function brief(seconds) {
        return seconds < 60 ? seconds + "s" : seconds % 3600 === 0 ? seconds / 3600 + "h"
             : seconds % 60 === 0 ? String(seconds / 60) : Util.formatSeconds(seconds)
    }

    // Opens with the chosen one in view.
    Component.onCompleted: Qt.callLater(reveal)
    onClockChanged: Qt.callLater(reveal)
    function reveal() {
        for (let i = 0; i < chips.count; i++) {
            const c = chips.itemAt(i)
            if (c && c.chosen)
                contentX = Math.max(0, Math.min(contentWidth - width, c.x + c.width / 2 - width / 2))
        }
    }

    implicitHeight: 28
    contentWidth: Math.max(width, row.width)
    contentHeight: height
    clip: contentWidth > width
    interactive: contentWidth > width
    flickableDirection: Flickable.HorizontalFlick
    boundsBehavior: Flickable.StopAtBounds
    WheelHandler {
        enabled: presets.interactive
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        onWheel: event => presets.contentX = Math.max(0, Math.min(presets.contentWidth - presets.width,
            presets.contentX - (event.angleDelta.y || event.angleDelta.x)))
    }

    Row {
        id: row
        x: Math.max(0, (presets.width - width) / 2)
        spacing: chips.count > 1 ? Math.max(1, Math.min(14, (presets.width - presets.chipsWidth) / (chips.count - 1))) : 0
        Repeater {
            id: chips
            model: presets.times
            Rectangle {
                id: chip
                required property int modelData
                readonly property bool chosen: presets.clock ? presets.draft.minute === modelData
                                                             : Math.round(presets.draft.ms / 1000) === modelData
                width: Math.max(28, time.implicitWidth + 12)
                height: 28
                radius: 14
                color: chosen ? Qt.alpha(presets.draft.accent, 0.22)
                     : hover.hovered ? Qt.alpha(Kirigami.Theme.textColor, 0.08) : "transparent"
                Behavior on color { ColorAnimation { duration: 120 } }
                Text {
                    id: time
                    anchors.centerIn: parent
                    text: presets.clock ? Util.clockMinute(chip.modelData) : presets.brief(chip.modelData)
                    color: Kirigami.Theme.textColor
                    opacity: chip.chosen || hover.hovered ? 1 : 0.65
                    font.pixelSize: 13
                    font.weight: chip.chosen ? Font.DemiBold : Font.Normal
                }
                HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
                TapHandler {
                    onTapped: {
                        if (presets.clock)
                            presets.draft.minute = chip.modelData
                        else
                            presets.draft.ms = chip.modelData * 1000
                    }
                }
                Accessible.role: Accessible.Button
                Accessible.name: presets.clock ? time.text : Util.formatDuration(modelData * 1000)
            }
        }
    }
}
