import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami
import io.github.budsft.vaemur

// Settings in sections: a list on the left (a row of icons when narrow) and
// the chosen section on the right. Only that section is built, so the
// animation galleries exist only while shown. The panel keeps one size as
// sections change; long sections scroll.
Item {
    id: page

    signal done()
    /// Height the sheet can give us (set by Sheet).
    property real availableHeight: 640

    implicitWidth: 780
    implicitHeight: Math.min(620, availableHeight)

    readonly property var s: Ui.settings
    readonly property bool narrow: width < 600
    readonly property var sections: [
        { name: "General", icon: "preferences-desktop-display", hint: "Layout and window", body: generalSection },
        { name: "Start animation", icon: "media-playback-start", hint: "Plays when a timer starts", body: startSection },
        { name: "Progress style", icon: "chronometer", hint: "How a running timer shows the time left", body: progressSection },
        { name: "Card look", icon: "preferences-desktop-wallpaper", hint: "What a timer's card is filled with", body: cardSection },
        { name: "Digits", icon: "preferences-desktop-font", hint: "How the time's digits change", body: digitSection },
        { name: "Presets", icon: "bookmarks", hint: "Quick durations and routines", body: presetsSection },
        { name: "Alerts", icon: "preferences-desktop-notification-bell", hint: "When a timer is done", body: alertsSection },
        { name: "About", icon: "help-about", hint: "Vaemur", body: aboutSection }
    ]
    readonly property int section: Math.max(0, Math.min(sections.length - 1, Ui.settingsSection))

    SheetHeader {
        id: header
        anchors.left: parent.left
        anchors.right: parent.right
        title: "Settings"
        icon: "configure"
    }

    // -- section list ------------------------------------------------------
    Flow {
        id: nav
        anchors.left: parent.left
        anchors.top: header.bottom
        anchors.topMargin: 4
        width: page.narrow ? parent.width : 190
        spacing: page.narrow ? 4 : 2
        flow: page.narrow ? Flow.LeftToRight : Flow.TopToBottom

        Repeater {
            model: page.sections
            delegate: Rectangle {
                id: item
                required property var modelData
                required property int index
                readonly property bool current: page.section === index
                width: page.narrow ? 44 : nav.width
                height: page.narrow ? 40 : 40
                radius: 11
                color: current ? Qt.alpha(Ui.accent, 0.16)
                     : (itemHover.hovered ? Qt.alpha(Kirigami.Theme.textColor, 0.07) : "transparent")
                Behavior on color { ColorAnimation { duration: 120 } }

                Rectangle {
                    visible: item.current && !page.narrow
                    width: 3
                    height: 18
                    radius: 1.5
                    x: 3
                    anchors.verticalCenter: parent.verticalCenter
                    color: Ui.accent
                }
                Kirigami.Icon {
                    id: itemIcon
                    x: page.narrow ? (parent.width - width) / 2 : 14
                    anchors.verticalCenter: parent.verticalCenter
                    width: 20
                    height: 20
                    source: item.modelData.icon
                }
                Text {
                    visible: !page.narrow
                    anchors.left: itemIcon.right
                    anchors.leftMargin: 10
                    anchors.right: parent.right
                    anchors.rightMargin: 8
                    anchors.verticalCenter: parent.verticalCenter
                    text: item.modelData.name
                    elide: Text.ElideRight
                    color: Kirigami.Theme.textColor
                    font.pixelSize: 13
                    font.weight: item.current ? Font.DemiBold : Font.Normal
                }

                HoverHandler { id: itemHover; cursorShape: Qt.PointingHandCursor }
                TapHandler { onTapped: Ui.settingsSection = item.index }
                QQC2.ToolTip.visible: page.narrow && itemHover.hovered
                QQC2.ToolTip.text: item.modelData.name
                QQC2.ToolTip.delay: 300
                Accessible.role: Accessible.PageTab
                Accessible.name: item.modelData.name
            }
        }
    }

    Kirigami.Separator {
        id: divider
        visible: !page.narrow
        anchors.left: nav.right
        anchors.leftMargin: 14
        anchors.top: nav.top
        anchors.bottom: footer.top
        anchors.bottomMargin: 8
    }

    // -- the chosen section --------------------------------------------------
    QQC2.ScrollView {
        id: scroll
        anchors.left: page.narrow ? parent.left : divider.right
        anchors.leftMargin: page.narrow ? 0 : 18
        anchors.right: parent.right
        anchors.top: page.narrow ? nav.bottom : nav.top
        anchors.topMargin: page.narrow ? 10 : 0
        anchors.bottom: footer.top
        anchors.bottomMargin: 8
        contentWidth: availableWidth
        clip: true
        // Breeze draws an as-needed scroll bar over the content; one that is
        // "always on" gets its own lane instead, and Breeze still hides it
        // when everything fits.
        QQC2.ScrollBar.vertical.policy: QQC2.ScrollBar.AlwaysOn

        Column {
            width: scroll.availableWidth
            spacing: 8

            Kirigami.Heading {
                level: 3
                text: page.sections[page.section].name
            }
            // An explicit width, so the section is laid out to fit the pane.
            Loader {
                width: parent.width
                sourceComponent: page.sections[page.section].body
            }
        }
    }

    RowLayout {
        id: footer
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        Item { Layout.fillWidth: true }
        QQC2.Button {
            text: "Done"
            highlighted: true
            onClicked: page.done()
        }
    }

    // Buttons for a ring setting (its ends or thickness), each showing a
    // small ring drawn that way.
    component RingChoice: RowLayout {
        id: endsChoice
        required property string key
        required property string fallback
        required property var choices
        spacing: 0
        Repeater {
            model: endsChoice.choices
            QQC2.Button {
                id: endsButton
                required property var modelData
                text: modelData.name
                checkable: true
                checked: (page.s[endsChoice.key] || endsChoice.fallback) === modelData.key
                onClicked: Ui.setSetting(endsChoice.key, modelData.key)
                contentItem: RowLayout {
                    spacing: Kirigami.Units.smallSpacing
                    ProgressRing {
                        Layout.preferredWidth: Kirigami.Units.iconSizes.smallMedium
                        Layout.preferredHeight: Kirigami.Units.iconSizes.smallMedium
                        color: Ui.accent
                        trackColor: Qt.alpha(Kirigami.Theme.textColor, 0.12)
                        thickness: Math.round(width * 0.2 * (endsButton.modelData.band || Ui.ringWeight.band))
                        progress: 0.7
                        tube: endsButton.modelData.strength || 0
                        ends: endsButton.modelData.band || endsButton.modelData.strength !== undefined ? (page.s.ring_ends || "flat") : endsButton.modelData.key
                    }
                    QQC2.Label {
                        text: endsButton.text
                    }
                }
            }
        }
    }

    // -- sections ------------------------------------------------------------

    Component {
        id: generalSection
        Kirigami.FormLayout {
            Kirigami.Separator { Kirigami.FormData.isSection: true; Kirigami.FormData.label: "Layout" }
            QQC2.ComboBox {
                Kirigami.FormData.label: "Open in:"
                model: Util.viewModes.filter(v => v.key !== "focus")
                textRole: "name"
                valueRole: "key"
                Component.onCompleted: currentIndex = Math.max(0, indexOfValue(page.s.view))
                onActivated: Ui.switchView(currentValue)
            }
            RowLayout {
                Kirigami.FormData.label: "Groups:"
                spacing: 0
                Repeater {
                    model: [{ key: "top", name: "Tabs on top", icon: "view-split-top-bottom" },
                            { key: "left", name: "Sidebar", icon: "view-split-left-right" }]
                    QQC2.Button {
                        required property var modelData
                        text: modelData.name
                        icon.name: modelData.icon
                        checkable: true
                        checked: (page.s.tabs || "top") === modelData.key
                        onClicked: Ui.setSetting("tabs", modelData.key)
                    }
                }
            }
            RowLayout {
                Kirigami.FormData.label: "Timer size:"
                spacing: 0
                Repeater {
                    model: ["Small", "Medium", "Large"]
                    QQC2.Button {
                        required property int index
                        required property string modelData
                        text: modelData
                        checkable: true
                        checked: page.s.card_size === index
                        onClicked: Ui.setSetting("card_size", index)
                    }
                }
            }
            RowLayout {
                Kirigami.FormData.label: "Interface size:"
                spacing: 0
                Repeater {
                    model: [80, 90, 100, 110, 120]
                    QQC2.Button {
                        required property int modelData
                        text: modelData + "%"
                        checkable: true
                        checked: page.s.interface_size === modelData
                        onClicked: Ui.setSetting("interface_size", modelData)
                        QQC2.ToolTip.visible: hovered
                        QQC2.ToolTip.delay: Kirigami.Units.toolTipDelay
                        QQC2.ToolTip.text: "Makes all of Vaemur smaller or larger, on top of the display's scale."
                    }
                }
            }
            QQC2.Button {
                visible: page.s.interface_size !== Ui.appliedInterfaceSize
                text: "Restart to apply"
                icon.name: "view-refresh"
                onClicked: Native.restart()
            }

            Kirigami.Separator { Kirigami.FormData.isSection: true; Kirigami.FormData.label: "Window" }
            GlowPicker {
                Kirigami.FormData.label: "Close button:"
                Layout.preferredWidth: 340
                value: page.s.close_glow
                mark: page.s.close_mark
                onPicked: key => Ui.setSetting("close_glow", key)
            }
            QQC2.Switch {
                text: "Show an × in its light"
                checked: page.s.close_mark
                onToggled: Ui.setSetting("close_mark", checked)
            }
            QQC2.Switch {
                Kirigami.FormData.label: "Taskbar:"
                text: "Show in the taskbar"
                checked: page.s.show_in_taskbar
                onToggled: Ui.setSetting("show_in_taskbar", checked)
            }
            QQC2.Switch {
                Kirigami.FormData.label: "Mini view:"
                text: "Keep above other windows"
                checked: page.s.keep_above_mini
                onToggled: Ui.setSetting("keep_above_mini", checked)
            }
        }
    }

    Component {
        id: startSection
        Column {
            spacing: 10
            QQC2.Label {
                width: parent.width
                wrapMode: Text.Wrap
                opacity: 0.7
                text: "Plays when a timer starts. Hover a tile to preview it. A group's template or a single timer can override this."
            }
            AnimationGallery {
                width: parent.width
                value: page.s.animation
                onPicked: key => Ui.setSetting("animation", key)
            }
            QQC2.Switch {
                width: parent.width
                text: "Reduce motion (no start animations, still progress styles and digits)"
                checked: page.s.reduce_motion
                onToggled: Ui.setSetting("reduce_motion", checked)
            }
        }
    }

    Component {
        id: progressSection
        Column {
            spacing: 10
            QQC2.Label {
                width: parent.width
                wrapMode: Text.Wrap
                opacity: 0.7
                text: "How a timer shows the time left: a ring in one of its styles, or a whole picture such as an hourglass, a candle or the moon. Animated ones redraw about 30 times a second while their timer runs and is on screen; Classic stays still. A group's template or a single timer can override this."
            }
            ProgressGallery {
                width: parent.width
                value: page.s.progress || "classic"
                onPicked: key => Ui.setSetting("progress", key)
            }
            GridLayout {
                width: parent.width
                columns: 3
                columnSpacing: Kirigami.Units.smallSpacing
                rowSpacing: Kirigami.Units.smallSpacing
                QQC2.Label { text: "Ring thickness:" }
                RingChoice { key: "ring_weight"; fallback: "medium"; choices: Util.ringWeights }
                Item { Layout.fillWidth: true }
                QQC2.Label { text: "Ring light:" }
                RingChoice { key: "ring_light"; fallback: "off"; choices: Util.ringLights }
                Item { Layout.fillWidth: true }
                QQC2.Label { text: "Classic ring ends:" }
                RingChoice { key: "ring_ends"; fallback: "flat"; choices: Util.ringEnds }
                Item { Layout.fillWidth: true }
                QQC2.Label { text: "Animated ring ends:" }
                RingChoice { key: "animated_ring_ends"; fallback: "round"; choices: Util.ringEnds }
                Item { Layout.fillWidth: true }
            }
            QQC2.Label {
                width: parent.width
                wrapMode: Text.Wrap
                opacity: 0.7
                font.pointSize: Kirigami.Theme.smallFont.pointSize
                text: "Ring light makes the Classic ring a neon tube and lets any style shine on its card, dimming as the time runs down. It costs next to nothing, as it changes only when the ring does."
            }
            QQC2.Switch {
                width: parent.width
                text: "Smooth Classic ring (redraws continuously)"
                checked: page.s.smooth_ring
                onToggled: Ui.setSetting("smooth_ring", checked)
            }
        }
    }

    Component {
        id: cardSection
        Column {
            spacing: 10
            QQC2.Label {
                width: parent.width
                wrapMode: Text.Wrap
                opacity: 0.7
                text: "What a timer's card is filled with. Still looks cost nothing; the moving ones animate only while their timer runs. Dark looks switch the card to light text. A group's template or a single timer can override this."
            }
            CardGallery {
                width: parent.width
                value: page.s.card_look || "plain"
                onPicked: key => Ui.setSetting("card_look", key)
            }
        }
    }

    Component {
        id: digitSection
        Column {
            spacing: 10
            QQC2.Label {
                width: parent.width
                wrapMode: Text.Wrap
                opacity: 0.7
                text: "How the time's digits change as a timer counts. Only the digits that change move, for about half a second; None swaps them at once. A group's template or a single timer can override this. Reduce motion (under Start animation) turns this off too."
            }
            DigitGallery {
                width: parent.width
                value: page.s.digits || "roll"
                onPicked: key => Ui.setSetting("digits", key)
            }
        }
    }

    Component {
        id: presetsSection
        Column {
            spacing: 10
            Kirigami.Heading { level: 4; text: "Durations"; opacity: 0.85 }
            DurationList { width: parent.width }
            Item { width: 1; height: 10 }
            Kirigami.Heading { level: 4; text: "Routines"; opacity: 0.85 }
            Row {
                spacing: Kirigami.Units.smallSpacing * 2
                QQC2.Label { text: "Pause between steps:"; anchors.verticalCenter: parent.verticalCenter }
                StepPauseBox {
                    pauseMs: page.s.step_pause_ms
                    onPicked: ms => Ui.setSetting("step_pause_ms", ms)
                }
            }
            QQC2.Label {
                width: parent.width
                wrapMode: Text.Wrap
                opacity: 0.7
                font.pointSize: Kirigami.Theme.smallFont.pointSize
                text: "The ring refills in it, then the next step starts counting. A routine can have a pause of its own."
            }
            RoutineList { width: parent.width }
        }
    }

    Component {
        id: alertsSection
        Kirigami.FormLayout {
            RowLayout {
                Kirigami.FormData.label: "Sound:"
                QQC2.Switch {
                    text: "Play a chime"
                    checked: page.s.sound
                    onToggled: Ui.setSetting("sound", checked)
                }
                QQC2.Button {
                    text: "Test"
                    icon.name: "media-playback-start"
                    flat: true
                    onClicked: App.timerFinished(-1, Ui.group.name, "Test", true, Util.pickChime(page.s.chime), false, false)
                }
            }
            ChimePicker {
                Kirigami.FormData.label: "Chime:"
                Layout.preferredWidth: 280
                enabled: page.s.sound
                allowInherit: false
                value: page.s.chime || "classic"
                onValueChanged: if (value !== page.s.chime) Ui.setSetting("chime", value)
            }
            QQC2.Label {
                Layout.maximumWidth: 300
                wrapMode: Text.Wrap
                opacity: 0.7
                font.pointSize: Kirigami.Theme.smallFont.pointSize
                text: "A finished timer keeps ringing until you dismiss it."
            }
            QQC2.Switch {
                Kirigami.FormData.label: "Notification:"
                text: "Show a desktop notification"
                checked: page.s.notify
                onToggled: Ui.setSetting("notify", checked)
            }
        }
    }

    Component {
        id: aboutSection
        Column {
            spacing: 14
            Row {
                spacing: 14
                Image {
                    source: Util.logo
                    sourceSize.width: 64
                    sourceSize.height: 64
                    width: 64
                    height: 64
                    fillMode: Image.PreserveAspectFit
                }
                Column {
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 2
                    QQC2.Label { text: "Vaemur " + Qt.application.version; font.pointSize: Kirigami.Theme.defaultFont.pointSize * 1.3; font.weight: Font.DemiBold }
                    QQC2.Label { text: "A light, focused timer"; opacity: 0.75 }
                    QQC2.Label { text: "MIT license"; opacity: 0.6; font.pointSize: Kirigami.Theme.smallFont.pointSize }
                }
            }
            QQC2.Label {
                width: parent.width
                wrapMode: Text.Wrap
                opacity: 0.75
                text: "Closing the window keeps running timers going in a tiny background process with a tray icon. Quit stops everything, running timers included; they pick up again when Vaemur next starts."
            }
            QQC2.Button {
                text: "Quit Vaemur"
                icon.name: "application-exit"
                onClicked: Ui.quit()
            }
        }
    }
}
