import QtQuick
import org.kde.kirigami as Kirigami
import io.github.budsft.vaemur

// Progress styles or card looks to pick by eye: the chosen one's name over
// a row of small samples that scrolls sideways.
Column {
    id: strip

    required property TimerDraft draft
    /// Progress styles, rather than card looks.
    property bool rings: false
    property string label
    readonly property string value: rings ? draft.progress : draft.card
    /// What "Default" is, and what to draw for it.
    readonly property string fallback: rings ? draft.defaultProgress : draft.defaultCard
    readonly property var options: [{ key: "inherit" }, { key: "random" }].concat(rings ? Util.progressStyles : Util.cardLooks)
    readonly property int current: Math.max(0, options.findIndex(o => o.key === value))
    spacing: 8

    function nameOf(key) {
        return rings ? Util.progressName(key) : Util.cardName(key)
    }
    function pick(key) {
        if (rings)
            draft.progress = key
        else
            draft.card = key
    }

    Item {
        width: parent.width
        height: title.implicitHeight
        Text {
            id: title
            text: strip.label
            color: Kirigami.Theme.textColor
            font.pixelSize: 13
        }
        Text {
            anchors.right: parent.right
            text: strip.value === "inherit" ? "Default (" + strip.nameOf(strip.fallback) + ")" : strip.nameOf(strip.value)
            color: Kirigami.Theme.textColor
            opacity: 0.6
            font.pixelSize: 13
        }
    }
    ListView {
        id: list
        width: parent.width
        height: strip.rings ? 50 : 56
        orientation: ListView.Horizontal
        spacing: 8
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        model: strip.options
        activeFocusOnTab: true
        Component.onCompleted: positionViewAtIndex(strip.current, ListView.Contain)
        function move(by) {
            const i = Math.max(0, Math.min(count - 1, strip.current + by))
            strip.pick(strip.options[i].key)
            positionViewAtIndex(i, ListView.Contain)
        }
        Keys.onLeftPressed: move(-1)
        Keys.onRightPressed: move(1)
        WheelHandler {
            acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
            onWheel: event => list.contentX = Math.max(0, Math.min(list.contentWidth - list.width,
                list.contentX - (event.angleDelta.y || event.angleDelta.x)))
        }

        delegate: Rectangle {
            id: tile
            required property var modelData
            readonly property string key: modelData.key
            readonly property bool chosen: strip.value === key
            readonly property bool random: key === "random" || (key === "inherit" && strip.fallback === "random")
            /// The style it shows; none for Random.
            readonly property string sample: key === "inherit" ? strip.fallback : key
            width: strip.rings ? 50 : 44
            height: list.height
            radius: 13
            color: strip.rings || random ? Qt.alpha(Kirigami.Theme.textColor, hover.hovered ? 0.1 : 0.05) : "transparent"

            Loader {
                anchors.fill: parent
                anchors.margins: strip.rings ? 9 : 0
                active: !tile.random
                sourceComponent: strip.rings ? ring : card
            }
            Component {
                id: ring
                Dial {
                    showText: false
                    thickness: 3.2
                    fraction: 0.72
                    accent: strip.draft.ringColor
                    progressStyle: tile.sample
                }
            }
            Component {
                id: card
                CardSample {
                    showDial: false
                    radius: 13
                    look: tile.sample
                    lookColor: strip.draft.lookColor
                }
            }
            Kirigami.Icon {
                visible: tile.key === "random"
                anchors.centerIn: parent
                width: 20
                height: 20
                source: "media-playlist-shuffle"
                isMask: true
                color: Kirigami.Theme.textColor
                opacity: 0.75
            }
            Text {
                visible: tile.key === "inherit"
                anchors.centerIn: parent
                text: "Auto"
                color: !strip.rings && !tile.random && Util.cardIsDark(tile.sample) ? "white" : Kirigami.Theme.textColor
                opacity: 0.85
                font.pixelSize: strip.rings && !tile.random ? 9 : 11
                font.weight: Font.Medium
            }
            Rectangle {
                anchors.fill: parent
                radius: parent.radius
                color: "transparent"
                border.width: tile.chosen ? 2 : 0
                border.color: list.activeFocus ? Kirigami.Theme.textColor : strip.draft.accent
            }
            HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
            TapHandler { onTapped: strip.pick(tile.key) }
            Tip { shown: hover.hovered; text: tile.key === "inherit" ? strip.draft.isTemplate ? "Settings' choice" : "The group's or Settings' choice" : strip.nameOf(tile.key) }
            Accessible.role: Accessible.RadioButton
            Accessible.name: strip.nameOf(key)
            Accessible.checked: chosen
        }
    }
}
