import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami
import io.github.budsft.vaemur

// What one step of a routine sounds like: a list by category. Picking a
// sound plays it and leaves the list open, to try others.
QQC2.Popup {
    id: popup

    property int step: -1
    property string value: "inherit"
    signal picked(int step, string sound)

    /// Opens it for a step, at the button `item`.
    function openFor(step, sound, item) {
        popup.step = step
        popup.value = sound
        popup.parent = item
        open()
        list.currentIndex = Math.max(0, Util.stepSounds.findIndex(s => s.key === sound))
        list.positionViewAtIndex(list.currentIndex, ListView.Center)
    }
    function pick(sound) {
        popup.value = sound
        popup.picked(popup.step, sound)
        if (sound !== "none" && sound !== "inherit")
            Native.previewChime(sound === "random" ? Util.pickChime(sound) : sound)
    }

    // Beside the button, kept inside the window.
    x: parent ? parent.width - width : 0
    y: parent ? parent.height + 4 : 0
    margins: 10
    width: 240
    height: 300
    padding: 6
    focus: true
    closePolicy: QQC2.Popup.CloseOnEscape | QQC2.Popup.CloseOnPressOutside

    contentItem: ListView {
        id: list
        clip: true
        focus: true
        // Sections need a real model: they can't look inside a JS array.
        model: ListModel {
            Component.onCompleted: append(Util.stepSounds)
        }
        boundsBehavior: Flickable.StopAtBounds
        keyNavigationEnabled: true
        highlightMoveDuration: 0
        QQC2.ScrollBar.vertical: QQC2.ScrollBar { id: bar; policy: QQC2.ScrollBar.AlwaysOn }
        Keys.onReturnPressed: popup.pick(Util.stepSounds[currentIndex].key)
        Keys.onEnterPressed: popup.pick(Util.stepSounds[currentIndex].key)
        Keys.onSpacePressed: popup.pick(Util.stepSounds[currentIndex].key)

        section.property: "category"
        section.delegate: QQC2.Label {
            required property string section
            width: ListView.view.width
            // The first few have no category.
            height: section.length ? implicitHeight + 12 : 0
            visible: section.length > 0
            leftPadding: 8
            verticalAlignment: Text.AlignBottom
            text: section
            opacity: 0.6
            font.pointSize: Kirigami.Theme.smallFont.pointSize
            font.weight: Font.DemiBold
        }

        delegate: QQC2.ItemDelegate {
            required property string key
            required property string name
            required property int index
            readonly property bool current: popup.value === key
            width: ListView.view.width - bar.width - 4
            highlighted: ListView.isCurrentItem && list.activeFocus
            Accessible.role: Accessible.RadioButton
            Accessible.name: Util.stepSoundName(key)
            Accessible.checked: current
            onClicked: {
                list.currentIndex = index
                popup.pick(key)
            }
            contentItem: RowLayout {
                spacing: 8
                QQC2.Label {
                    Layout.fillWidth: true
                    text: name
                    elide: Text.ElideRight
                    font.weight: current ? Font.DemiBold : Font.Normal
                }
                Kirigami.Icon {
                    visible: current
                    Layout.preferredWidth: 16
                    Layout.preferredHeight: 16
                    source: "checkmark"
                }
            }
        }
    }
}
