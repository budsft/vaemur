import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami
import io.github.budsft.vaemur

// Picks a time of day for a timer to end at: an hour and a minute wheel, how
// far off that is, and the next few half hours as one-tap choices.
ColumnLayout {
    id: picker

    /// The time to show first, as a minute of the day (-1: the next half
    /// hour); `minute` follows the wheels after that.
    property int initial: -1
    property int minute: initial >= 0 ? initial : soon[0]
    property bool ready: false
    property bool syncing: false
    property double now: Date.now()
    /// The next half hours, the first at least 10 minutes off.
    readonly property var soon: {
        const d = new Date(Date.now() + 10 * 60000)
        const first = Math.ceil((d.getHours() * 60 + d.getMinutes()) / 30)
        return [0, 1, 2, 3, 4].map(i => (first + i) * 30 % 1440)
    }
    spacing: 8

    function setMinute(m) {
        syncing = true
        hours.currentIndex = Math.floor(m / 60)
        minutes.currentIndex = m % 60
        syncing = false
        update()
    }
    function update() {
        if (ready && !syncing)
            picker.minute = hours.currentIndex * 60 + minutes.currentIndex
    }

    // Wheels are filled in after the first layout; set them only then.
    Timer {
        interval: 0
        running: true
        onTriggered: {
            const m = picker.minute
            picker.ready = true
            picker.setMinute(m)
        }
    }
    // "In 2 h 5 min" stays right while the editor is open.
    Timer {
        interval: 5000
        repeat: true
        running: picker.visible
        onTriggered: picker.now = Date.now()
    }

    RowLayout {
        Layout.alignment: Qt.AlignHCenter
        spacing: 2
        Wheel {
            id: hours
            model: 24
            unit: "hour"
            label: Util.clockHour
            Layout.preferredWidth: Util.clock12h ? 84 : 58
            onPicked: picker.update()
        }
        QQC2.Label { text: ":"; font.pixelSize: 22; Layout.bottomMargin: 18 }
        Wheel {
            id: minutes
            model: 60
            unit: "min"
            onPicked: picker.update()
        }
    }

    QQC2.Label {
        Layout.alignment: Qt.AlignHCenter
        opacity: 0.75
        text: {
            const at = Util.nextClockTime(picker.minute, picker.now)
            const today = new Date(at).getDate() === new Date(picker.now).getDate()
            return "Ends " + (today ? "" : "tomorrow ") + "at " + Util.clockMinute(picker.minute)
                   + " if started now, in " + Util.formatDuration(Math.max(60000, Math.ceil((at - picker.now) / 60000) * 60000))
        }
    }

    Flow {
        Layout.fillWidth: true
        spacing: 6
        Repeater {
            model: picker.soon
            delegate: Chip {
                required property int modelData
                label: Util.clockMinute(modelData)
                selected: picker.minute === modelData
                onTapped: picker.setMinute(modelData)
            }
        }
    }
}
