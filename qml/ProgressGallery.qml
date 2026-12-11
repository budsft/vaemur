import QtQuick
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami
import io.github.budsft.vaemur

// Tiles for every progress style, each a live dial. The selected one and the
// hovered one animate; the rest show a still frame.
Flow {
    id: gallery

    property string value: "classic"
    signal picked(string key)
    spacing: 8

    readonly property var tiles: Util.progressStyles.concat([{ key: "random", name: "Random", hint: "An animated style, a different one each start" }])

    Repeater {
        model: gallery.tiles
        delegate: Rectangle {
            id: tile
            required property var modelData
            required property int index
            readonly property bool selected: gallery.value === modelData.key
            readonly property bool random: modelData.key === "random"
            // Random previews a different style every couple of seconds.
            property int shuffle: 0
            width: 104
            height: 118
            radius: 14
            color: selected ? Qt.alpha(Ui.accent, 0.16) : (tileHover.hovered ? Qt.alpha(Kirigami.Theme.textColor, 0.07) : Qt.alpha(Kirigami.Theme.textColor, 0.035))
            border.width: selected ? 1.5 : 0
            border.color: Ui.accent

            Timer {
                interval: 1800
                repeat: true
                running: tile.random && (tileHover.hovered || tile.selected)
                onTriggered: tile.shuffle++
            }

            Dial {
                id: dial
                y: 16
                anchors.horizontalCenter: parent.horizontalCenter
                width: 58
                height: 58
                thickness: 4
                showText: false
                fraction: 0.72
                running: tileHover.hovered || tile.selected
                progressStyle: tile.random ? Util.progressStyles[1 + (tile.index + tile.shuffle) % (Util.progressStyles.length - 1)].key
                                           : tile.modelData.key
                Kirigami.Icon {
                    anchors.centerIn: parent
                    visible: tile.random
                    width: 18
                    height: 18
                    isMask: true
                    color: Ui.accent
                    source: "media-playlist-shuffle"
                }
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
