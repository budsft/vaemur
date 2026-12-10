import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami
import io.github.budsft.vaemur

// Hours / minutes / seconds wheels plus one-tap presets.
ColumnLayout {
    id: picker

    /// The value to show first; `valueMs` follows the wheels after that.
    property double initialMs: 300000
    property double valueMs: initialMs
    property bool ready: false
    readonly property var presets: [60, 180, 300, 600, 900, 1500, 2700, 3600]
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

    RowLayout {
        Layout.alignment: Qt.AlignHCenter
        spacing: 2
        Wheel { id: hours; model: 100; unit: "hours" }
        QQC2.Label { text: ":"; font.pixelSize: 22; Layout.bottomMargin: 18 }
        Wheel { id: minutes; model: 60; unit: "min" }
        QQC2.Label { text: ":"; font.pixelSize: 22; Layout.bottomMargin: 18 }
        Wheel { id: seconds; model: 60; unit: "sec" }
    }

    Flow {
        Layout.fillWidth: true
        spacing: 6
        Repeater {
            model: picker.presets
            delegate: Rectangle {
                required property int modelData
                readonly property bool selected: Math.round(picker.valueMs / 1000) === modelData
                width: presetText.implicitWidth + 20
                height: 28
                radius: 14
                color: selected ? Ui.accent : (presetHover.hovered ? Qt.alpha(Kirigami.Theme.textColor, 0.1) : Qt.alpha(Kirigami.Theme.textColor, 0.05))
                Text {
                    id: presetText
                    anchors.centerIn: parent
                    text: modelData >= 3600 ? (modelData / 3600) + " h" : (modelData / 60) + " min"
                    color: parent.selected ? "white" : Kirigami.Theme.textColor
                    font.pixelSize: 12
                }
                HoverHandler { id: presetHover; cursorShape: Qt.PointingHandCursor }
                TapHandler { onTapped: picker.setMs(modelData * 1000) }
            }
        }
    }
}
