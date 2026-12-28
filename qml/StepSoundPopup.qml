import QtQuick
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami
import io.github.budsft.vaemur

// What one step of a routine sounds like: a list by category. Picking a
// sound plays it and leaves the list open, to try others.
QQC2.Popup {
    id: popup

    property int step: -1
    property string value: "inherit"
    property color accent: Ui.accent
    signal picked(int step, string sound)

    /// Opens it for a step, at the button `item`.
    function openFor(step, sound, item) {
        popup.step = step
        popup.value = sound
        popup.parent = item
        open()
        list.currentIndex = Math.max(0, Util.stepSounds.findIndex(s => s.key === sound))
        list.positionViewAtIndex(list.currentIndex, ListView.Center)
        list.forceActiveFocus()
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
    width: 224
    height: 300
    padding: 6
    focus: true
    closePolicy: QQC2.Popup.CloseOnEscape | QQC2.Popup.CloseOnPressOutside
    background: PopupPanel {}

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
        Keys.onReturnPressed: popup.pick(Util.stepSounds[currentIndex].key)
        Keys.onEnterPressed: popup.pick(Util.stepSounds[currentIndex].key)
        Keys.onSpacePressed: popup.pick(Util.stepSounds[currentIndex].key)

        section.property: "category"
        section.delegate: Text {
            required property string section
            // The first few have no category.
            height: section.length ? 30 : 0
            visible: section.length > 0
            leftPadding: 10
            bottomPadding: 4
            verticalAlignment: Text.AlignBottom
            text: section
            color: Kirigami.Theme.textColor
            opacity: 0.55
            font.pixelSize: 11
            font.weight: Font.DemiBold
        }

        delegate: PickEntry {
            required property string key
            required property string name
            required property int index
            width: list.width
            text: name
            chosen: popup.value === key
            current: list.activeFocus && list.currentIndex === index
            accent: popup.accent
            Accessible.name: Util.stepSoundName(key)
            onClicked: {
                list.currentIndex = index
                popup.pick(key)
            }
        }
    }
}
