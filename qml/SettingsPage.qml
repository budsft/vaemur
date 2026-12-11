import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami
import io.github.budsft.vaemur

ColumnLayout {
    id: page
    signal done()
    implicitWidth: 560
    spacing: 10

    readonly property var s: Ui.settings

    SheetHeader { title: "Settings"; icon: "configure" }

    Kirigami.Heading { level: 4; text: "Start animation" }
    QQC2.Label {
        Layout.fillWidth: true
        wrapMode: Text.Wrap
        opacity: 0.7
        text: "Plays when a timer starts. A group's template or a single timer can override it."
    }
    AnimationGallery {
        Layout.fillWidth: true
        value: page.s.animation
        onPicked: key => Ui.setSetting("animation", key)
    }

    Kirigami.Heading { level: 4; text: "Progress style"; Layout.topMargin: 8 }
    QQC2.Label {
        Layout.fillWidth: true
        wrapMode: Text.Wrap
        opacity: 0.7
        text: "How the ring looks while a timer runs. Animated styles redraw about 30 times a second while one is running and on screen; Classic stays still. A group's template or a single timer can override it."
    }
    ProgressGallery {
        Layout.fillWidth: true
        value: page.s.progress || "classic"
        onPicked: key => Ui.setSetting("progress", key)
    }

    Kirigami.FormLayout {
        Layout.fillWidth: true

        QQC2.Switch {
            Kirigami.FormData.label: "Motion:"
            text: "Reduce motion (no start animations, still progress styles)"
            checked: page.s.reduce_motion
            onToggled: Ui.setSetting("reduce_motion", checked)
        }
        QQC2.Switch {
            text: "Smooth ring (redraws continuously)"
            checked: page.s.smooth_ring
            onToggled: Ui.setSetting("smooth_ring", checked)
        }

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
                        { key: "left", name: "Sidebar on the left", icon: "view-split-left-right" }]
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

        Kirigami.Separator { Kirigami.FormData.isSection: true; Kirigami.FormData.label: "Window" }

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

        Kirigami.Separator { Kirigami.FormData.isSection: true; Kirigami.FormData.label: "When a timer is done" }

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
                onClicked: App.timerFinished(-1, Ui.group.name, "Test", true, Util.pickChime(page.s.chime), false)
            }
        }
        ChimePicker {
            Kirigami.FormData.label: "Chime:"
            Layout.preferredWidth: 260
            enabled: page.s.sound
            allowInherit: false
            value: page.s.chime || "classic"
            onValueChanged: if (value !== page.s.chime) Ui.setSetting("chime", value)
        }
        QQC2.Switch {
            Kirigami.FormData.label: "Notification:"
            text: "Show a desktop notification"
            checked: page.s.notify
            onToggled: Ui.setSetting("notify", checked)
        }
    }

    Kirigami.Separator { Layout.fillWidth: true; Layout.topMargin: 6 }

    RowLayout {
        Layout.fillWidth: true
        spacing: 10
        Image {
            source: Util.logo
            sourceSize.width: 40
            sourceSize.height: 40
            Layout.preferredWidth: 40
            Layout.preferredHeight: 40
            fillMode: Image.PreserveAspectFit
        }
        ColumnLayout {
            spacing: 0
            Layout.fillWidth: true
            QQC2.Label { text: "Vaemur " + Qt.application.version; font.weight: Font.DemiBold }
            QQC2.Label { text: "A light, focused timer · MIT license"; opacity: 0.7 }
        }
        QQC2.Button {
            text: "Quit"
            icon.name: "application-exit"
            onClicked: Ui.quit()
        }
        QQC2.Button {
            text: "Done"
            highlighted: true
            onClicked: page.done()
        }
    }
}
