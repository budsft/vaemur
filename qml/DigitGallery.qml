import QtQuick
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami
import io.github.budsft.vaemur

// Tiles for every digit style, each counting down in its style while the
// gallery is shown, so they can be compared side by side.
Flow {
    id: gallery

    property string value: "roll"
    signal picked(string key)
    spacing: 8

    // One tick for every tile: 1:05 down to 0:00, then back up.
    property int tick: 0
    readonly property string sample: Util.formatSeconds(65 - tick % 66)
    Timer {
        interval: 1000
        repeat: true
        running: gallery.visible
        onTriggered: gallery.tick++
    }

    readonly property var tiles: Util.digitStyles.concat([{ key: "random", name: "Random", hint: "A style per timer start" }])

    Repeater {
        model: gallery.tiles
        delegate: Rectangle {
            id: tile
            required property var modelData
            readonly property bool selected: gallery.value === modelData.key
            width: 104
            height: 84
            radius: 14
            color: selected ? Qt.alpha(Ui.accent, 0.16) : (tileHover.hovered ? Qt.alpha(Kirigami.Theme.textColor, 0.07) : Qt.alpha(Kirigami.Theme.textColor, 0.035))
            border.width: selected ? 1.5 : 0
            border.color: Ui.accent

            TimeText {
                anchors.horizontalCenter: parent.horizontalCenter
                y: 12
                text: gallery.sample
                // Random shows a different style each tick.
                style: tile.modelData.key === "random" ? Util.resolveDigits("random", "", "", gallery.tick) : tile.modelData.key
                color: Kirigami.Theme.textColor
                accent: Ui.accent
                font.pixelSize: 28
                font.weight: Font.Medium
                font.features: { "tnum": 1 }
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 10
                width: parent.width - 8
                horizontalAlignment: Text.AlignHCenter
                elide: Text.ElideRight
                text: tile.modelData.name
                color: Kirigami.Theme.textColor
                font.pixelSize: 11
                font.weight: tile.selected ? Font.DemiBold : Font.Normal
            }

            HoverHandler { id: tileHover; cursorShape: Qt.PointingHandCursor }
            TapHandler {
                onTapped: {
                    gallery.value = tile.modelData.key
                    gallery.picked(tile.modelData.key)
                }
            }
            QQC2.ToolTip.visible: tileHover.hovered
            QQC2.ToolTip.text: tile.modelData.hint
            QQC2.ToolTip.delay: 600
            Accessible.role: Accessible.RadioButton
            Accessible.name: tile.modelData.name
        }
    }
}
