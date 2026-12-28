import QtQuick
import QtQuick.Controls as QQC2
import io.github.budsft.vaemur

// The list a setting opens into: [{key, name, category}], the chosen one
// marked. Arrow keys and Enter work too.
QQC2.Popup {
    id: pop

    property var options: []
    property string value
    property color accent: Ui.accent
    signal picked(string key)

    function pick(key) {
        pop.close()
        pop.picked(key)
    }

    width: 224
    height: Math.min(300, list.contentHeight + topPadding + bottomPadding)
    padding: 6
    margins: 10
    focus: true
    closePolicy: QQC2.Popup.CloseOnEscape | QQC2.Popup.CloseOnPressOutside
    background: PopupPanel {}
    onOpened: {
        list.currentIndex = Math.max(0, options.findIndex(o => o.key === value))
        list.positionViewAtIndex(list.currentIndex, ListView.Center)
        list.forceActiveFocus()
    }

    contentItem: ListView {
        id: list
        clip: true
        model: pop.options
        boundsBehavior: Flickable.StopAtBounds
        keyNavigationEnabled: true
        highlightMoveDuration: 0
        Keys.onReturnPressed: pop.pick(pop.options[currentIndex].key)
        Keys.onEnterPressed: pop.pick(pop.options[currentIndex].key)
        delegate: PickEntry {
            required property var modelData
            required property int index
            width: list.width
            text: modelData.name
            note: modelData.category || ""
            chosen: modelData.key === pop.value
            current: list.activeFocus && list.currentIndex === index
            accent: pop.accent
            onClicked: pop.pick(modelData.key)
        }
    }
}
