pragma Singleton
import QtQuick
import org.kde.kirigami as Kirigami
import io.github.budsft.vaemur

// QML-side view state, parsed once per change from the Rust properties,
// plus the signals views use to ask the window for sheets.
QtObject {
    id: ui

    readonly property var settings: JSON.parse(App.settingsJson)
    readonly property var groups: JSON.parse(App.groupsJson)
    readonly property var group: groups[App.currentGroup] || fallbackGroup
    readonly property color accent: group.accent
    readonly property var featured: JSON.parse(App.featuredJson)
    readonly property real cardScale: Util.cardScales[settings.card_size] || 1
    readonly property bool hasFinished: groups.some(g => g.finished > 0)
    /// Group tabs in a sidebar on the left instead of along the top.
    readonly property bool sideTabs: settings.tabs === "left"

    readonly property Component groupMenu: Component { GroupMenu {} }
    readonly property Component viewMenu: Component { ViewMenu {} }

    function popupGroupMenu(index, parentItem) {
        groupMenu.createObject(parentItem, { groupIndex: index }).popup()
    }

    function popupViewMenu(parentItem) {
        viewMenu.createObject(parentItem).popup()
    }

    /// Plasma's global animation speed; 0 means animations are off.
    readonly property real motion: settings.reduce_motion ? 0 : Kirigami.Units.longDuration / 200

    property string view: "regular"
    /// The last non-mini, non-focus view, to return to.
    property string lastFullView: "regular"
    /// Row shown in the Focus view.
    property int focusRow: 0

    readonly property var fallbackGroup: ({
        name: "", icon: "general", accent: "#8b5cf6", count: 0, running: 0, finished: 0,
        template: { label: "", duration_ms: 300000, animation: "inherit", repeat: false, sound: true, auto_start: false }
    })

    signal editTimer(int row)
    signal newTimer()
    signal editGroup(int index)
    signal editTemplate(int index)
    signal newGroup()
    signal openSettings()
    signal confirmDeleteGroup(int index)
    signal switchView(string view)
    signal closeSheet()

    /// The Settings section last shown (for this session).
    property int settingsSection: 0
    /// The tab shown in the timer and template editors.
    property int editorTab: 0

    /// The layer a dragged timer floats in (set by Main).
    property Item dragLayer: null

    /// Set while quitting, so the window lets itself close.
    property bool quitting: false

    function quit() {
        ui.quitting = true
        Qt.quit()
    }

    function setSetting(key, value) {
        App.setSetting(key, String(value))
    }

    function focusTimer(row) {
        ui.focusRow = row
        ui.switchView("focus")
    }
}
