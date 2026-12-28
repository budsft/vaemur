import QtQuick
import QtQuick.Window
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami
import io.github.budsft.vaemur

// An in-window modal panel. Its content is loaded only while open.
Item {
    id: sheet

    property real radius: 18
    readonly property bool shown: loader.status === Loader.Ready && loader.item !== null

    /// The page draws its own margins and close button (`ownFrame`); the
    /// panel then also eases to a new size when the page turns.
    readonly property bool ownFrame: loader.item !== null && loader.item.ownFrame === true

    signal opening()

    visible: shown || fade.running
    z: 100

    function open(url, props) {
        sheet.opening()
        loader.setSource(url, props)
        // Unless the page put it on a field of its own.
        if (loader.item && !holds(loader.item, Window.activeFocusItem))
            loader.item.forceActiveFocus()
    }

    function close() {
        loader.source = ""
    }

    function holds(ancestor, item) {
        while (item && item !== ancestor)
            item = item.parent
        return !!item
    }

    Rectangle {
        anchors.fill: parent
        radius: sheet.radius
        color: "black"
        opacity: sheet.shown ? 0.38 : 0
        Behavior on opacity { NumberAnimation { id: fade; duration: 140 } }
    }

    // The backdrop takes every press, hover and wheel, so nothing reaches
    // the timers underneath (passive handlers would let clicks through and
    // start a timer); a click outside the panel closes the sheet.
    MouseArea {
        anchors.fill: parent
        enabled: sheet.shown
        hoverEnabled: true
        acceptedButtons: Qt.AllButtons
        onClicked: sheet.close()
        onWheel: wheel => wheel.accepted = true
    }

    Rectangle {
        id: panel
        visible: sheet.shown
        anchors.centerIn: parent
        width: Math.min(sheet.width - 24, loader.item ? loader.item.implicitWidth + 2 * sidePad : 400)
        height: Math.min(sheet.height - 24, fullHeight)
        radius: sheet.ownFrame ? 22 : 16
        readonly property real pad: sheet.ownFrame ? 0 : 16
        readonly property real sidePad: sheet.ownFrame ? 0 : 20
        readonly property real fullHeight: flick.contentHeight + 2 * pad
        // Only between pages, not while the sheet opens.
        property bool settled: false
        Timer {
            interval: 160
            running: sheet.shown && sheet.ownFrame
            onTriggered: panel.settled = true
        }
        Connections {
            target: sheet
            function onShownChanged() { if (!sheet.shown) panel.settled = false }
        }
        Behavior on width { enabled: panel.settled; NumberAnimation { duration: 180 * Ui.motion; easing.type: Easing.OutCubic } }
        Behavior on height { enabled: panel.settled; NumberAnimation { duration: 180 * Ui.motion; easing.type: Easing.OutCubic } }
        color: Kirigami.Theme.backgroundColor
        border.width: 1
        border.color: Qt.alpha(Kirigami.Theme.textColor, 0.14)
        scale: sheet.shown ? 1 : 0.96
        Behavior on scale { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }

        // Clicks on the panel's empty space stay in the panel.
        MouseArea {
            anchors.fill: parent
            hoverEnabled: true
            acceptedButtons: Qt.AllButtons
            onWheel: wheel => wheel.accepted = false
        }

        Flickable {
            id: flick
            anchors.fill: parent
            anchors.margins: panel.pad
            anchors.leftMargin: panel.sidePad
            anchors.rightMargin: panel.sidePad
            contentWidth: width
            contentHeight: loader.item ? loader.item.implicitHeight : 0
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            QQC2.ScrollBar.vertical: QQC2.ScrollBar { id: flickBar }
            // Against the room there is, not a height still easing there.
            readonly property bool overflows: panel.fullHeight > sheet.height - 24 + 1

            // Leaves the scroll bar its own lane when the page is too tall.
            Loader {
                id: loader
                width: flick.width - (flick.overflows ? flickBar.width + 4 : 0)
                height: item ? item.implicitHeight : 0
            }
        }

        // Close, in the corner of every sheet (like Cancel for editors).
        IconButton {
            visible: !sheet.ownFrame
            anchors.top: parent.top
            anchors.right: parent.right
            anchors.margins: 12
            size: 30
            icon: "window-close"
            tip: "Close"
            onClicked: sheet.close()
        }
    }

    // Pages that size themselves to the room they get (Settings) read this.
    Binding {
        target: loader.item
        property: "availableHeight"
        value: sheet.height - 24 - 32
        when: loader.item !== null && loader.item.availableHeight !== undefined
    }

    Connections {
        target: loader.item
        ignoreUnknownSignals: true
        function onDone() { sheet.close() }
    }
}
