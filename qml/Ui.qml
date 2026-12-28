pragma Singleton
import QtQuick
import org.kde.kirigami as Kirigami
import io.github.budsft.vaemur

// QML-side view state, parsed once per change from the Rust properties,
// plus the signals views use to ask the window for sheets.
QtObject {
    id: ui

    readonly property var settings: JSON.parse(App.settingsJson)
    /// Each group's color as stored ("#rrggbb" or "none") is `accentKey`;
    /// `accent` is the color to draw.
    readonly property var groups: JSON.parse(App.groupsJson).map(
        g => Object.assign(g, { accentKey: g.accent, accent: ui.accentColor(g.accent) }))
    readonly property var group: groups[App.currentGroup] || fallbackGroup
    readonly property color accent: group.accent
    readonly property var featured: JSON.parse(App.featuredJson)
    readonly property real cardScale: Util.cardScales[settings.card_size] || 1
    readonly property var ringWeight: Util.ringWeight(settings.ring_weight)
    /// The interface size this window started with: Qt applies a new one
    /// only on restart (Native.restart).
    property int appliedInterfaceSize: 100
    Component.onCompleted: appliedInterfaceSize = settings.interface_size
    /// The gray drawn for "no color": between the theme's text and
    /// background (set by Main), so it suits light and dark themes.
    property color neutral: "#7c7f83"
    /// The same on a dark card look, whatever the theme.
    readonly property color neutralOnDark: "#b2b5b9"
    /// "No color" in card looks: a mid gray in either theme, since the
    /// looks are tuned for mid-tone accents (a light gray would wash a dark
    /// theme's card out under its light text).
    readonly property color neutralLook: "#7f8288"
    /// A stored color ("#rrggbb" or "none") → the color to draw.
    function accentColor(key) {
        return !key || key === "none" ? ui.neutral : key
    }
    /// The same for one part ("ring", "button" or "card") of a timer, gray
    /// when the color is kept off that part.
    function partColor(key, parts, part, onDark) {
        const none = !key || key === "none" || (parts && !parts[part])
        return none ? (onDark ? ui.neutralOnDark : ui.neutral) : key
    }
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
        name: "", icon: "general", accent: ui.neutral, accentKey: "none",
        colorParts: { ring: true, button: true, card: true }, count: 0, running: 0, finished: 0,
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
    /// Opens the sound list of a step in the routine editor (DevCapture).
    signal pickStepSound(int step)

    /// The Settings section last shown (for this session).
    property int settingsSection: 0
    /// The tab shown in the template editor. The timer editor turns to its
    /// look at 1 and a routine's steps at 3.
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
