import QtQuick
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami
import io.github.budsft.vaemur

// Tiles for every card look, each a tiny card. The selected one and the
// hovered one move; the rest stay still.
Flow {
    id: gallery

    property string value: "plain"
    signal picked(string key)
    spacing: 8

    readonly property var tiles: Util.cardLooks.concat([{ key: "random", name: "Random", hint: "A look per timer start" }])

    Repeater {
        model: gallery.tiles
        delegate: Rectangle {
            id: tile
            required property var modelData
            required property int index
            readonly property bool selected: gallery.value === modelData.key
            readonly property bool random: modelData.key === "random"
            property int shuffle: 0
            width: 104
            height: 132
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

            CardSample {
                y: 10
                anchors.horizontalCenter: parent.horizontalCenter
                width: 70
                height: 86
                look: tile.random ? Util.cardLooks[1 + (tile.index + tile.shuffle) % (Util.cardLooks.length - 1)].key
                                  : tile.modelData.key
                live: tileHover.hovered || tile.selected
            }
            Kirigami.Icon {
                visible: tile.random
                x: parent.width - width - 8
                y: 8
                width: 16
                height: 16
                isMask: true
                color: Ui.accent
                source: "media-playlist-shuffle"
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
