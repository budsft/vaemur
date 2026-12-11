import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami
import io.github.budsft.vaemur

// Hours / minutes / seconds wheels, -/+ steps beside them, and one-tap
// presets (edited in Settings › Presets; the last chip keeps the time shown).
ColumnLayout {
    id: picker

    /// The value to show first; `valueMs` follows the wheels after that.
    property double initialMs: 300000
    property double valueMs: initialMs
    property bool ready: false
    readonly property var presets: Ui.settings.durations || []
    readonly property int shownSeconds: Math.round(valueMs / 1000)
    spacing: 8

    property bool syncing: false

    function setMs(ms) {
        const total = Math.round(ms / 1000)
        syncing = true
        hours.currentIndex = Math.min(99, Math.floor(total / 3600))
        minutes.currentIndex = Math.floor((total % 3600) / 60)
        seconds.currentIndex = total % 60
        syncing = false
        update()
    }
    /// Adds (or takes away) time, staying within 0:00:01 to 99:59:59.
    function adjust(deltaMs) {
        setMs(Math.max(1000, Math.min(100 * 3600000 - 1000, valueMs + deltaMs)))
    }
    function keepAsPreset() {
        Ui.setSetting("durations", JSON.stringify(presets.concat([shownSeconds])))
    }
    function update() {
        if (!ready)
            return
        const ms = ((hours.currentIndex * 60 + minutes.currentIndex) * 60 + seconds.currentIndex) * 1000
        picker.valueMs = Math.max(1000, ms)
    }

    // Wheels are filled in after the first layout; set them only then.
    Timer {
        interval: 0
        running: true
        onTriggered: {
            picker.ready = true
            picker.setMs(picker.initialMs)
        }
    }

    component Wheel: ColumnLayout {
        property alias currentIndex: tumbler.currentIndex
        property alias model: tumbler.model
        property string unit
        spacing: 0
        QQC2.Tumbler {
            id: tumbler
            Layout.preferredWidth: 58
            Layout.preferredHeight: 108
            visibleItemCount: 3
            wrap: true
            onMovingChanged: if (!moving) picker.update()
            onCurrentIndexChanged: if (!moving && !picker.syncing) picker.update()
            delegate: Text {
                required property int index
                required property var modelData
                text: Util.pad(modelData)
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                color: Kirigami.Theme.textColor
                opacity: 1.0 - Math.abs(QQC2.Tumbler.displacement) / (tumbler.visibleItemCount / 2) * 0.75
                font.pixelSize: 22
                font.weight: Font.Medium
                font.features: { "tnum": 1 }
            }
        }
        QQC2.Label {
            Layout.alignment: Qt.AlignHCenter
            text: parent.unit
            opacity: 0.6
            font.pointSize: Kirigami.Theme.smallFont.pointSize
        }
    }

    component Step: QQC2.Button {
        required property int deltaMs
        text: (deltaMs < 0 ? "−" : "+") + " " + Util.formatDuration(Math.abs(deltaMs))
        autoRepeat: true
        autoRepeatDelay: 400
        autoRepeatInterval: 120
        Layout.fillWidth: true
        enabled: deltaMs < 0 ? picker.valueMs > 1000 : picker.valueMs < 100 * 3600000 - 1000
        onClicked: picker.adjust(deltaMs)
        background: Rectangle {
            radius: height / 2
            color: parent.down ? Qt.alpha(Ui.accent, 0.25)
                 : parent.hovered ? Qt.alpha(Kirigami.Theme.textColor, 0.1) : Qt.alpha(Kirigami.Theme.textColor, 0.05)
        }
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: 2
        ColumnLayout {
            Layout.preferredWidth: 92
            Layout.maximumWidth: 92
            Layout.alignment: Qt.AlignVCenter
            Layout.bottomMargin: 18
            spacing: 2
            Step { deltaMs: -60000 }
            Step { deltaMs: -10000 }
        }
        Item { Layout.fillWidth: true }
        Wheel { id: hours; model: 100; unit: "hours" }
        QQC2.Label { text: ":"; font.pixelSize: 22; Layout.bottomMargin: 18 }
        Wheel { id: minutes; model: 60; unit: "min" }
        QQC2.Label { text: ":"; font.pixelSize: 22; Layout.bottomMargin: 18 }
        Wheel { id: seconds; model: 60; unit: "sec" }
        Item { Layout.fillWidth: true }
        ColumnLayout {
            Layout.preferredWidth: 92
            Layout.maximumWidth: 92
            Layout.alignment: Qt.AlignVCenter
            Layout.bottomMargin: 18
            spacing: 2
            Step { deltaMs: 60000 }
            Step { deltaMs: 10000 }
        }
    }

    component Chip: Rectangle {
        id: chip
        property string label
        property bool selected: false
        property string tip
        signal tapped()
        width: chipText.implicitWidth + 20
        height: 28
        radius: 14
        color: selected ? Ui.accent : (chipHover.hovered ? Qt.alpha(Kirigami.Theme.textColor, 0.1) : Qt.alpha(Kirigami.Theme.textColor, 0.05))
        Text {
            id: chipText
            anchors.centerIn: parent
            text: chip.label
            color: chip.selected ? Util.ink(Ui.accent) : Kirigami.Theme.textColor
            font.pixelSize: 12
        }
        HoverHandler { id: chipHover; cursorShape: Qt.PointingHandCursor }
        TapHandler { onTapped: chip.tapped() }
        QQC2.ToolTip.visible: tip.length > 0 && chipHover.hovered
        QQC2.ToolTip.delay: 500
        QQC2.ToolTip.text: tip
    }

    Flow {
        Layout.fillWidth: true
        spacing: 6
        Repeater {
            model: picker.presets
            delegate: Chip {
                required property int modelData
                label: Util.formatDuration(modelData * 1000)
                selected: picker.shownSeconds === modelData
                onTapped: picker.setMs(modelData * 1000)
            }
        }
        Chip {
            visible: picker.ready && picker.presets.indexOf(picker.shownSeconds) < 0 && picker.presets.length < 24
            label: "+ Keep " + Util.formatDuration(picker.valueMs)
            opacity: 0.8
            tip: "Add this time to the presets (edit them in Settings › Presets)"
            onTapped: picker.keepAsPreset()
        }
    }
}
