import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami
import io.github.budsft.vaemur

// The frame of the timer and template editors: a header, pill tabs, the
// chosen tab's page (scrolling when it doesn't fit) and the buttons, which
// always stay in view. Children are the pages, one per tab; all of them
// exist, so the editor can read every field when saving. The panel keeps
// the tallest page's height, so it doesn't jump between tabs.
Item {
    id: shell

    property string title
    property string icon
    property color accent: Ui.accent
    /// A line under the header (empty for none).
    property string intro
    /// [{name, icon}], one per page.
    property var tabs: []
    property alias current: tabBar.current
    /// The buttons along the bottom.
    property alias buttons: footer.data
    default property alias pages: body.data
    /// Height the sheet can give us (set by Sheet).
    property real availableHeight: 640

    signal done()

    implicitWidth: 460
    implicitHeight: Math.min(availableHeight,
        top.implicitHeight + 10 + tabBar.height + 12 + tallest + 12 + footer.implicitHeight)

    readonly property real tallest: {
        let h = 0
        for (let i = 0; i < body.children.length; i++)
            h = Math.max(h, body.children[i].implicitHeight)
        return h
    }

    // Pages other than the current one are see-through and disabled rather
    // than hidden: a hidden page's layout would measure as empty, and the
    // panel would change height between tabs.
    function bindPages() {
        for (let i = 0; i < body.children.length; i++) {
            const page = body.children[i]
            const n = i
            page.width = Qt.binding(() => body.width)
            page.opacity = Qt.binding(() => shell.current === n ? 1 : 0)
            page.enabled = Qt.binding(() => shell.current === n)
        }
    }
    Component.onCompleted: {
        bindPages()
        Ui.editorTab = 0
    }
    // DevCapture switches tabs through Ui.editorTab.
    Connections {
        target: Ui
        function onEditorTabChanged() { shell.current = Ui.editorTab }
    }
    onCurrentChanged: scroll.contentItem.contentY = 0

    Column {
        id: top
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.rightMargin: 34 // the sheet's close button
        spacing: 2
        SheetHeader {
            width: parent.width
            title: shell.title
            icon: shell.icon
            accent: shell.accent
        }
        QQC2.Label {
            visible: shell.intro.length > 0
            width: parent.width
            wrapMode: Text.Wrap
            opacity: 0.7
            text: shell.intro
        }
    }

    EditorTabs {
        id: tabBar
        anchors.top: top.bottom
        anchors.topMargin: 10
        model: shell.tabs
        accent: shell.accent
    }

    Rectangle {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: tabBar.bottom
        anchors.topMargin: 6
        height: 1
        color: Qt.alpha(Kirigami.Theme.textColor, 0.1)
    }

    QQC2.ScrollView {
        id: scroll
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: tabBar.bottom
        anchors.topMargin: 12
        anchors.bottom: footer.top
        anchors.bottomMargin: 12
        contentWidth: availableWidth
        contentHeight: body.height
        clip: true
        // Breeze draws an as-needed scroll bar over the content; one that is
        // always on gets its own lane instead.
        QQC2.ScrollBar.vertical.policy: body.height > scroll.height + 1 ? QQC2.ScrollBar.AlwaysOn
                                                                         : QQC2.ScrollBar.AlwaysOff

        Item {
            id: body
            width: scroll.availableWidth
            height: {
                const page = body.children[shell.current]
                return page ? page.implicitHeight : 0
            }
        }
    }

    RowLayout {
        id: footer
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
    }
}
