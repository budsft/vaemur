import QtQuick
import QtQuick.Window
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami
import io.github.budsft.vaemur

Window {
    id: root

    readonly property var sizes: ({
        mini: [300, 84],
        compact: [360, 520],
        regular: [760, 560],
        focus: [440, 500]
    })
    readonly property var minSizes: ({
        mini: [300, 84],
        compact: [300, 240],
        regular: [380, 320],
        focus: [300, 320]
    })
    readonly property bool mini: Ui.view === "mini"
    readonly property real cornerRadius: mini ? height / 2 : 18
    property bool recentFinish: false

    title: "Vaemur"
    flags: Qt.Window | Qt.FramelessWindowHint
    color: "transparent"
    visible: false
    minimumWidth: minSizes[Ui.view][0]
    minimumHeight: minSizes[Ui.view][1]
    maximumHeight: mini ? 84 : 16777215
    maximumWidth: mini ? 300 : 16777215

    function sizeFor(view) {
        const saved = Ui.settings.sizes ? Ui.settings.sizes[view] : undefined
        return view === "mini" ? sizes.mini : (saved || sizes[view])
    }

    function applyView(view) {
        if (view === "regular" || view === "compact")
            Ui.lastFullView = view
        if (Ui.view !== view) {
            Ui.view = view
            if (view !== "focus")
                Ui.setSetting("view", view)
        }
        const s = sizeFor(view)
        root.width = s[0]
        root.height = s[1]
        applyWindowState.restart()
    }

    function showWindow() {
        if (!root.visible) {
            root.show()
            applyWindowState.restart()
        }
        root.raise()
        root.requestActivate()
    }

    function hideWindow() {
        sheet.close()
        root.hide()
    }

    // -- startup --------------------------------------------------------------
    Component.onCompleted: {
        Native.configureWindow(root)
        const start = Native.startView || Ui.settings.view
        applyView(start === "focus" ? "regular" : start)
        Native.armDue(App.nextDueMs)
        showWindow()
    }

    // Closing only hides: timers keep running. Quitting really closes.
    onClosing: close => {
        if (Ui.quitting)
            return
        close.accepted = false
        hideWindow()
    }

    onVisibleChanged: {
        if (visible) {
            Clock.refresh()
            releaseMemory.stop()
        } else {
            releaseMemory.restart()
        }
        quitCheck.restart()
    }

    // Hidden: the views are already unloaded; let JS and the heap shrink.
    Timer {
        id: releaseMemory
        interval: 1500
        onTriggered: {
            gc()
            Native.releaseMemory(root)
        }
    }

    onWidthChanged: saveSize.restart()
    onHeightChanged: saveSize.restart()

    Timer {
        id: saveSize
        interval: 700
        onTriggered: if (root.visible && !root.mini)
            App.saveWindowSize(Ui.view, root.width, root.height)
    }

    // KWin needs the window mapped before a script can find it.
    Timer {
        id: applyWindowState
        interval: 120
        onTriggered: if (root.visible)
            Native.applyWindowState(!Ui.settings.show_in_taskbar, root.mini && Ui.settings.keep_above_mini)
    }

    Connections {
        target: Ui
        function onSettingsChanged() { applyWindowState.restart() }
        function onSwitchView(view) { root.applyView(view) }
        function onCloseSheet() { sheet.close() }
        function onEditTimer(row) { sheet.open("TimerEditor.qml", { row: row }) }
        function onNewTimer() { sheet.open("TimerEditor.qml", { row: -1 }) }
        function onEditGroup(index) { sheet.open("GroupEditor.qml", { groupIndex: index }) }
        function onNewGroup() { sheet.open("GroupEditor.qml", { groupIndex: -1 }) }
        function onEditTemplate(index) { sheet.open("TemplateEditor.qml", { groupIndex: index }) }
        function onOpenSettings() { sheet.open("SettingsPage.qml", {}) }
        function onConfirmDeleteGroup(index) { sheet.open("ConfirmDelete.qml", { groupIndex: index }) }
    }

    // -- time, alerts, tray ---------------------------------------------------
    Binding {
        target: Clock
        property: "active"
        value: root.visible && (App.runningCount > 0 || Ui.hasFinished)
    }
    Binding {
        target: Clock
        property: "phase"
        value: App.nextDueMs > 0 ? App.nextDueMs % 1000 : 0
    }

    Connections {
        target: App
        function onNextDueMsChanged() { Native.armDue(App.nextDueMs) }
        function onRunningCountChanged() { quitCheck.restart() }
        function onRingingCountChanged() { quitCheck.restart() }
        // A routine moved on: one soft cue (cut short by the next one).
        function onRoutineStep(timerId, label, step, cue, chime) {
            if (cue)
                Native.previewChime(chime)
            Clock.refresh()
        }
        function onTimerFinished(timerId, group, label, sound, chime, repeating, daily) {
            const name = label || "Timer"
            if (Ui.settings.notify)
                Native.notify(repeating && !daily ? name + " — round done" : name + " is done",
                              daily ? group + " · again tomorrow"
                              : repeating ? group + " · next round started" : group,
                              repeating ? -1 : timerId)
            // A finished timer keeps ringing (Native.ringing below) until it
            // is dismissed; this covers a repeating round and the test button.
            if (sound)
                Native.playChime(chime)
            root.recentFinish = true
            recentFinishReset.restart()
            Clock.refresh()
        }
    }

    Connections {
        target: Native
        function onDue() { App.processDue() }
        function onActivateRequested() { root.showWindow() }
        function onTrayMenuAboutToShow() { Native.setTrayTimers(App.trayTimers()) }
        function onQuitRequested() { Ui.quit() }
        function onAlertsOpenChanged() { quitCheck.restart() }
        function onSnoozeRequested(timerId, ms) { App.addTimeId(timerId, ms) }
        function onDismissRequested(timerId) {
            if (timerId >= 0)
                App.dismissId(timerId)
            else
                App.dismissAll()
        }
        function onTrayActivated() {
            if (root.visible && root.active)
                root.hideWindow()
            else
                root.showWindow()
        }
    }

    Binding {
        target: Native
        property: "trayVisible"
        value: App.runningCount > 0 || App.ringingCount > 0
    }
    // A finished timer's notification stays up until the timer is dismissed,
    // snoozed, reset or deleted.
    Binding {
        target: Native
        property: "finishedTimers"
        value: App.finishedIds
    }
    // The chime first: ringing starts playing it right away.
    Binding {
        target: Native
        property: "chime"
        value: App.ringingChime
    }
    Binding {
        target: Native
        property: "ringing"
        value: App.ringingCount > 0
    }
    Binding {
        target: Native
        property: "trayToolTip"
        value: {
            const f = Ui.featured
            if (!f) return ""
            const more = App.runningCount > 1 ? " · " + App.runningCount + " running" : ""
            return f.state === 1 ? (f.label || "Timer") + " ends at " + Util.clockTime(f.endMs) + more
                                 : (f.label || "Timer") + more
        }
    }

    Timer {
        id: recentFinishReset
        interval: 120000
        onTriggered: root.recentFinish = false
    }

    // A hidden window has nothing to draw. With timers running, hand them to
    // the light background process (a few MiB instead of a Qt Quick scene);
    // with none, exit, leaving time after a finish for the notification.
    Timer {
        id: quitCheck
        readonly property bool busy: App.runningCount > 0 || App.ringingCount > 0 || Native.alertsOpen
        interval: busy ? 12000 : (root.recentFinish ? 120000 : 1500)
        onTriggered: {
            if (root.visible || sheet.shown)
                return
            if (busy)
                Native.enterBackground()
            else
                Ui.quit()
        }
    }

    Loader {
        active: Native.devCapture.length > 0
        source: "DevCapture.qml"
        onLoaded: item.window = root
    }


    // -- frame ----------------------------------------------------------------
    Rectangle {
        id: frame
        anchors.fill: parent
        radius: root.cornerRadius
        color: Kirigami.Theme.backgroundColor
        border.width: 1
        border.color: Qt.alpha(Kirigami.Theme.textColor, 0.14)
        Behavior on radius { NumberAnimation { duration: 150 } }

        // "No color" follows the theme.
        Binding {
            target: Ui
            property: "neutral"
            value: Qt.tint(frame.Kirigami.Theme.backgroundColor, Qt.alpha(frame.Kirigami.Theme.textColor, 0.66))
        }

        // Full-window hover tracking drives the hidden chrome.
        HoverHandler {
            id: windowHover
        }

        Repeater {
            model: 9
            delegate: Item {
                required property int index
                Shortcut {
                    sequence: "Ctrl+" + (index + 1)
                    onActivated: if (index < Ui.groups.length) App.currentGroup = index
                }
            }
        }

        Loader {
            id: viewLoader
            anchors.fill: parent
            active: root.visible
            // While a sheet is open the timers take no input at all: a click
            // on a sheet's button must never reach a card underneath.
            enabled: !sheet.shown
            // Regular and Compact reserve the chrome strip themselves, so a
            // sidebar can run the full height.
            anchors.topMargin: Ui.view === "focus" ? 22 : 0
            source: {
                switch (Ui.view) {
                case "mini": return "MiniView.qml"
                case "compact": return "CompactView.qml"
                case "focus": return "FocusView.qml"
                default: return "RegularView.qml"
                }
            }
        }

        WindowChrome {
            anchors.fill: parent
            window: root
            hover: windowHover
            mini: root.mini
            radius: root.cornerRadius
            onCloseRequested: root.hideWindow()
        }

        // A dragged timer floats here, over the views but under sheets.
        Item {
            id: dragLayer
            anchors.fill: parent
            z: 50
            Component.onCompleted: Ui.dragLayer = dragLayer
        }

        Sheet {
            id: sheet
            anchors.fill: parent
            radius: root.cornerRadius
            onOpening: if (root.mini) root.applyView("regular")
        }
    }

    // -- keyboard -------------------------------------------------------------
    Shortcut { sequence: "Ctrl+Q"; onActivated: Ui.quit() }
    Shortcut { sequence: "Ctrl+W"; onActivated: root.hideWindow() }
    Shortcut { sequence: "Ctrl+,"; onActivated: Ui.openSettings() }
    Shortcut { sequence: "Ctrl+N"; onActivated: Ui.newTimer() }
    Shortcut { sequence: "N"; enabled: !sheet.shown; onActivated: App.addTimer(App.currentGroup) }
    Shortcut {
        sequence: "Ctrl+M"
        onActivated: {
            const order = ["regular", "compact", "mini", "focus"]
            root.applyView(order[(order.indexOf(Ui.view) + 1) % order.length])
        }
    }
    Shortcut {
        sequences: ["Ctrl+Tab", "Ctrl+PgDown"]
        onActivated: App.currentGroup = (App.currentGroup + 1) % Ui.groups.length
    }
    Shortcut {
        sequences: ["Ctrl+Shift+Tab", "Ctrl+PgUp"]
        onActivated: App.currentGroup = (App.currentGroup + Ui.groups.length - 1) % Ui.groups.length
    }
    Shortcut { sequences: ["Ctrl+=", "Ctrl++"]; onActivated: Ui.setSetting("card_size", Math.min(2, Ui.settings.card_size + 1)) }
    Shortcut { sequence: "Ctrl+-"; onActivated: Ui.setSetting("card_size", Math.max(0, Ui.settings.card_size - 1)) }
    Shortcut { sequence: "Ctrl+D"; onActivated: App.dismissAll() }
    Shortcut {
        sequence: "Escape"
        onActivated: {
            if (sheet.shown) sheet.close()
            else if (Ui.view === "focus") root.applyView(Ui.lastFullView)
        }
    }
}
