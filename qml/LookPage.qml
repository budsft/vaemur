import QtQuick
import org.kde.kirigami as Kirigami
import io.github.budsft.vaemur

// How a timer looks: its color and where that shows, its ring, its card,
// and the smaller touches. A template leaves the color to its group.
Column {
    id: page

    required property TimerDraft draft
    spacing: 18

    function choices(fallbackName, more) {
        return [{ key: "inherit", name: "Default (" + fallbackName + ")" }].concat(more)
    }

    Column {
        visible: !page.draft.isTemplate
        width: parent.width
        spacing: 11
        Item {
            width: parent.width
            height: 22
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: "Color"
                color: Kirigami.Theme.textColor
                font.pixelSize: 13
            }
            // What the color shows on.
            Row {
                anchors.right: parent.right
                spacing: 4
                enabled: page.draft.colorKey !== "none"
                opacity: enabled ? 1 : 0.35
                Repeater {
                    model: [{ key: "ring", name: "Ring" }, { key: "button", name: "Button" }, { key: "card", name: "Card" }]
                    Rectangle {
                        id: part
                        required property var modelData
                        readonly property bool on: page.draft.shownParts[modelData.key]
                        width: partName.implicitWidth + 18
                        height: 22
                        radius: 11
                        color: on ? Qt.alpha(page.draft.accent, 0.22)
                             : partHover.hovered ? Qt.alpha(Kirigami.Theme.textColor, 0.08) : "transparent"
                        Text {
                            id: partName
                            anchors.centerIn: parent
                            text: part.modelData.name
                            color: Kirigami.Theme.textColor
                            opacity: part.on ? 1 : 0.6
                            font.pixelSize: 12
                        }
                        HoverHandler { id: partHover; cursorShape: Qt.PointingHandCursor }
                        TapHandler { onTapped: page.draft.togglePart(part.modelData.key) }
                        Tip {
                            shown: partHover.hovered
                            text: (part.on ? "The color shows on the " : "Show the color on the ") + part.modelData.name.toLowerCase()
                        }
                        Accessible.role: Accessible.CheckBox
                        Accessible.name: "Color on the " + modelData.name.toLowerCase()
                        Accessible.checked: on
                    }
                }
            }
        }
        // Room at the ends for the mark around the chosen dot.
        ColorRow {
            x: 4
            width: parent.width - 8
            draft: page.draft
        }
    }
    LookStrip { width: parent.width; draft: page.draft; rings: true; label: "Ring" }
    LookStrip { width: parent.width; draft: page.draft; label: "Card" }
    Column {
        width: parent.width
        PickLine {
            width: parent.width
            label: "Ring light"
            accent: page.draft.accent
            value: page.draft.light
            options: page.choices(Util.ringLight(page.draft.defaultLight).name, Util.ringLights)
            onPicked: key => page.draft.light = key
        }
        PickLine {
            width: parent.width
            label: "Digit motion"
            accent: page.draft.accent
            value: page.draft.digits
            options: page.choices(Util.digitName(page.draft.defaultDigits), [{ key: "random", name: "Random" }].concat(Util.digitStyles))
            onPicked: key => page.draft.digits = key
        }
        PickLine {
            width: parent.width
            label: "Start animation"
            accent: page.draft.accent
            value: page.draft.animation
            options: page.choices(Util.animationName(page.draft.defaultAnimation),
                                  [{ key: "random", name: "Random" }, { key: "none", name: "None" }].concat(Util.animations))
            onPicked: key => page.draft.animation = key
        }
    }
}
