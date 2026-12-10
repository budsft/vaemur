import QtQuick
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami
import io.github.budsft.vaemur

// Tiles for every start animation; hovering previews, clicking selects.
Flow {
    id: gallery

    property string value: "random"
    signal picked(string key)
    spacing: 8

    readonly property var tiles: [{ key: "random", name: "Random", hint: "A different one each start" },
                                  { key: "none", name: "None", hint: "Start quietly" }].concat(Util.animations)

    Repeater {
        model: gallery.tiles
        delegate: Rectangle {
            id: tile
            required property var modelData
            readonly property bool selected: gallery.value === modelData.key
            width: 104
            height: 112
            radius: 14
            color: selected ? Qt.alpha(Ui.accent, 0.16) : (tileHover.hovered ? Qt.alpha(Kirigami.Theme.textColor, 0.07) : Qt.alpha(Kirigami.Theme.textColor, 0.035))
            border.width: selected ? 1.5 : 0
            border.color: Ui.accent

            function preview() {
                let k = modelData.key
                if (k === "random")
                    k = Util.animations[Math.floor(Math.random() * Util.animations.length)].key
                if (k !== "none")
                    dial.startAnimation.play(k)
            }

            Dial {
                id: dial
                y: 12
                anchors.horizontalCenter: parent.horizontalCenter
                width: 62
                height: 62
                thickness: 4
                timeText: "5:00"
                Kirigami.Icon {
                    anchors.centerIn: parent
                    visible: tile.modelData.key === "random" || tile.modelData.key === "none"
                    width: 20
                    height: 20
                    isMask: true
                    color: Ui.accent
                    source: tile.modelData.key === "random" ? "media-playlist-shuffle" : "media-playback-start"
                }
                showText: tile.modelData.key !== "random" && tile.modelData.key !== "none"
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

            HoverHandler {
                id: tileHover
                cursorShape: Qt.PointingHandCursor
                onHoveredChanged: if (hovered) tile.preview()
            }
            TapHandler {
                onTapped: {
                    gallery.value = tile.modelData.key
                    gallery.picked(tile.modelData.key)
                    tile.preview()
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
