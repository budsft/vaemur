import QtQuick
import QtQuick.Shapes
import org.kde.kirigami as Kirigami
import io.github.budsft.vaemur

// The ring as the control, with the time in its middle to type over.
//
// For a duration, one turn is an hour and further turns add hours. For an
// end time it is a clock face, the arc running from now until then. A
// routine shows an arc per step; pressing one asks for its steps.
Item {
    id: input

    required property TimerDraft draft
    readonly property bool clock: draft.kind === "endsAt"
    readonly property bool routine: draft.kind === "routine"
    readonly property real band: 9
    /// From the edge to the middle of the ring: room for the handle.
    readonly property real inset: 14
    readonly property real ringRadius: width / 2 - inset
    signal stepsRequested()

    implicitWidth: 252
    implicitHeight: 252

    // Where the arc begins and how far it reaches, in turns. Both ease to a
    // new time, but follow the pointer directly.
    readonly property real begins: {
        if (!clock)
            return 0
        const d = new Date(draft.now)
        return (d.getHours() % 12 * 60 + d.getMinutes()) / 720
    }
    readonly property real reach: !opened || routine ? 0 : clock ? draft.untilMs / 43200000 : draft.ms / 3600000
    property real shownBegins: begins
    property real shownReach: reach
    readonly property bool eases: !drag.pressed && Ui.motion > 0
    Behavior on shownBegins { enabled: input.eases; NumberAnimation { duration: 320 * Ui.motion; easing.type: Easing.OutCubic } }
    Behavior on shownReach { enabled: input.eases; NumberAnimation { duration: 320 * Ui.motion; easing.type: Easing.OutCubic } }
    /// The arc sweeps out as the editor opens.
    property bool opened: false
    Component.onCompleted: opened = true

    // -- the ring ------------------------------------------------------------
    Item {
        anchors.fill: parent
        visible: opacity > 0
        opacity: input.routine ? 0 : 1
        Behavior on opacity { NumberAnimation { duration: 160 * Ui.motion } }

        // A tick a minute (or twelve, on the clock), the fifths longer.
        Repeater {
            model: 60
            Item {
                id: tick
                required property int index
                readonly property bool fifth: index % 5 === 0
                anchors.fill: parent
                rotation: index * 6
                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: input.inset + input.band + 8
                    width: tick.fifth ? 2 : 1
                    height: tick.fifth ? 7 : 4
                    radius: 1
                    color: Kirigami.Theme.textColor
                    opacity: tick.fifth ? 0.38 : 0.16
                }
            }
        }
        ProgressRing {
            anchors.fill: parent
            anchors.margins: input.inset - input.band / 2
            thickness: input.band
            rotation: input.shownBegins * 360
            color: input.draft.ringColor
            // A full turn behind the arc, once it's past one.
            trackColor: input.shownReach > 1 ? Qt.alpha(input.draft.ringColor, 0.38) : Qt.alpha(Kirigami.Theme.textColor, 0.09)
            progress: input.shownReach > 1 ? input.shownReach % 1 : input.shownReach
            ends: "round"
        }
        // Now, on the clock.
        Item {
            anchors.fill: parent
            visible: input.clock
            rotation: input.shownBegins * 360
            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                y: input.inset - height / 2
                width: 7
                height: 7
                radius: 3.5
                color: Util.ink(input.draft.ringColor)
            }
        }
        // The handle.
        Item {
            anchors.fill: parent
            rotation: (input.shownBegins + input.shownReach) * 360
            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                y: input.inset - height / 2
                width: 26
                height: 26
                radius: 13
                color: "white"
                border.width: 5
                border.color: input.draft.ringColor
                scale: drag.pressed ? 1.16 : drag.over ? 1.08 : 1
                Behavior on scale { NumberAnimation { duration: 110 } }
            }
        }
    }

    // -- a routine's steps ---------------------------------------------------
    Item {
        anchors.fill: parent
        visible: opacity > 0
        opacity: input.routine ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 160 * Ui.motion } }

        Repeater {
            model: input.routine ? input.draft.steps : []
            Shape {
                id: arc
                required property var modelData
                required property int index
                readonly property int count: input.draft.steps.length
                readonly property real before: input.draft.steps.slice(0, index).reduce((sum, s) => sum + s.duration_ms, 0)
                readonly property real degrees: modelData.duration_ms / Math.max(1, input.draft.roundMs) * 360
                // Rounded arcs need a gap wider than their caps; many steps
                // are cut straight and closer instead.
                readonly property bool rounded: count <= 16
                readonly property real gap: count < 2 ? 0 : rounded ? 7 : 1.5
                anchors.fill: parent
                preferredRendererType: Shape.CurveRenderer
                opacity: drag.step < 0 || drag.step === index ? 1 : 0.45
                Behavior on opacity { NumberAnimation { duration: 120 } }
                ShapePath {
                    strokeWidth: input.band
                    strokeColor: Qt.alpha(input.draft.ringColor, arc.index % 2 ? 0.42 : 1)
                    fillColor: "transparent"
                    capStyle: arc.rounded ? ShapePath.RoundCap : ShapePath.FlatCap
                    PathAngleArc {
                        centerX: input.width / 2
                        centerY: input.height / 2
                        radiusX: input.ringRadius
                        radiusY: input.ringRadius
                        startAngle: -90 + arc.before / Math.max(1, input.draft.roundMs) * 360 + Math.min(arc.gap, arc.degrees * 0.8) / 2
                        sweepAngle: Math.max(0.4, arc.degrees - arc.gap)
                    }
                }
            }
        }
    }

    // -- turning it ----------------------------------------------------------
    MouseArea {
        id: drag
        anchors.fill: parent
        hoverEnabled: true
        /// The pointer is on the ring.
        readonly property bool over: containsMouse && onRing(mouseX, mouseY)
        /// The routine's step under the pointer, or -1.
        readonly property int step: {
            if (!input.routine || !over)
                return -1
            let left = turnAt(mouseX, mouseY) * input.draft.roundMs
            return input.draft.steps.findIndex(s => (left -= s.duration_ms) < 0)
        }
        cursorShape: pressed && !input.routine ? Qt.ClosedHandCursor : over ? Qt.PointingHandCursor : Qt.ArrowCursor

        property real last: 0
        /// Whole turns so far: hours, or halves of the day.
        property int turns: 0

        function onRing(x, y) {
            const d = Math.hypot(x - width / 2, y - height / 2)
            return d > input.ringRadius - 22 && d < input.ringRadius + 18
        }
        /// 0 at the top, clockwise to 1.
        function turnAt(x, y) {
            const a = Math.atan2(x - width / 2, height / 2 - y) / (2 * Math.PI)
            return a < 0 ? a + 1 : a
        }
        function put(turn) {
            if (input.clock) {
                input.draft.minute = Math.round(((turns % 2 + 2) % 2 + turn) * 144) * 5 % 1440
                return
            }
            // Held at a minute when turned back past the top, so turning
            // forward again picks up at once.
            turns = Math.max(-1, Math.min(99, turns))
            input.draft.ms = turns < 0 ? 60000
                : Math.max(1, Math.min(99 * 60 + 59, Math.round((turns + turn) * 60))) * 60000
        }

        onPressed: event => {
            if (!onRing(event.x, event.y)) {
                event.accepted = false
                return
            }
            if (input.routine)
                return
            input.forceActiveFocus()
            const turn = turnAt(event.x, event.y)
            const at = input.clock ? input.draft.minute % 720 / 720 : input.draft.ms / 3600000 % 1
            turns = Math.floor(input.clock ? input.draft.minute / 720 : input.draft.ms / 3600000)
            // The handle near the top, grabbed a hair across it.
            if (turn - at > 0.9)
                turns--
            else if (at - turn > 0.9)
                turns++
            last = turn
            put(turn)
        }
        onPositionChanged: event => {
            if (!pressed || input.routine)
                return
            const turn = turnAt(event.x, event.y)
            if (last > 0.75 && turn < 0.25)
                turns++
            else if (last < 0.25 && turn > 0.75)
                turns--
            last = turn
            put(turn)
        }
        onClicked: if (input.routine) input.stepsRequested()
        onWheel: event => {
            if (input.routine || !event.angleDelta.y)
                return
            const by = event.angleDelta.y > 0 ? 1 : -1
            if (input.clock)
                input.draft.minute = (input.draft.minute + by * 5 + 1440) % 1440
            else
                input.draft.ms = Math.max(1000, Math.min(100 * 3600000 - 1000, input.draft.ms + by * 60000))
        }
    }

    // -- the middle ----------------------------------------------------------
    Column {
        id: middle
        anchors.centerIn: parent
        spacing: 2
        TimeInput {
            visible: !input.routine
            anchors.horizontalCenter: parent.horizontalCenter
            draft: input.draft
            size: (input.draft.ms >= 36000000 && !input.clock ? 33 : 38) * Math.min(1, input.width / 252)
        }
        Text {
            visible: input.routine
            anchors.horizontalCenter: parent.horizontalCenter
            readonly property var step: input.draft.steps[drag.step] || null
            readonly property int rounds: input.draft.routine ? input.draft.routine.rounds ?? 1 : 1
            text: Util.formatShort(step ? step.duration_ms : input.draft.roundMs * Math.max(1, rounds))
            color: Kirigami.Theme.textColor
            font.pixelSize: 38
            font.features: { "tnum": 1 }
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            width: Math.min(implicitWidth, input.width * 0.62)
            elide: Text.ElideRight
            color: Kirigami.Theme.textColor
            opacity: 0.6
            font.pixelSize: 12
            text: {
                if (!input.routine)
                    return input.draft.when
                const s = input.draft.steps
                if (s[drag.step])
                    return s[drag.step].label || "Step " + (drag.step + 1)
                const rounds = input.draft.routine.rounds ?? 1
                return s.length + (s.length === 1 ? " step" : " steps")
                     + (rounds === 0 ? " a round, repeating" : rounds > 1 ? " × " + rounds : "")
            }
        }
    }
    // Keeps a time that isn't a preset yet. It hangs below the middle, so
    // the digits stay put as it comes and goes.
    Text {
        id: keep
        readonly property var presets: Ui.settings.durations || []
        readonly property int seconds: Math.round(input.draft.ms / 1000)
        readonly property bool offered: input.draft.kind === "duration" && !drag.pressed
                                        && presets.length < 24 && presets.indexOf(seconds) < 0
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: middle.bottom
        anchors.topMargin: 12
        visible: opacity > 0
        enabled: offered
        opacity: !offered ? 0 : keepHover.hovered ? 1 : 0.6
        Behavior on opacity { NumberAnimation { duration: 140 } }
        text: "+ Keep"
        color: Kirigami.Theme.textColor
        font.pixelSize: 12
        HoverHandler { id: keepHover; cursorShape: Qt.PointingHandCursor }
        TapHandler { onTapped: Ui.setSetting("durations", JSON.stringify(keep.presets.concat([keep.seconds]))) }
        Tip { shown: keepHover.hovered; text: "Add " + Util.formatDuration(input.draft.ms) + " to the presets (edit them in Settings › Presets)" }
        Accessible.role: Accessible.Button
        Accessible.name: "Keep " + Util.formatDuration(input.draft.ms) + " as a preset"
    }
}
