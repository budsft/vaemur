import QtQuick
import io.github.budsft.vaemur

// Drag a timer by its body: it lifts out of the view and follows the
// pointer while the others slide aside to show where it will land. Let go
// over a group tab to move it into that group.
DragHandler {
    id: dh

    /// The delegate being dragged (a TimerCard or TimerRow).
    required property TimerItem timer
    /// The part that lifts and follows the pointer.
    required property Item visual
    /// The GridView or ListView the delegate lives in.
    required property Flickable view
    /// Maps a point in `view` coordinates to the slot index there, or -1.
    property var slotAt: p => -1

    target: null
    dragThreshold: 8
    // Neither the view's flicking nor a button underneath may take it over.
    grabPermissions: PointerHandler.CanTakeOverFromAnything
    cursorShape: active ? Qt.ClosedHandCursor : Qt.ArrowCursor
    enabled: Ui.dragLayer !== null

    function follow() {
        const s = centroid.scenePosition
        const lp = Ui.dragLayer.mapFromItem(null, s.x - timer.grabOffset.x, s.y - timer.grabOffset.y)
        visual.x = lp.x
        visual.y = lp.y

        const vp = view.mapFromItem(null, s.x, s.y)
        // Scroll a long view when the pointer nears its edges.
        if (vp.y < 24 && view.contentY > view.originY)
            view.contentY = Math.max(view.originY, view.contentY - 12)
        else if (vp.y > view.height - 24 && view.contentY < view.originY + view.contentHeight - view.height)
            view.contentY = view.contentY + 12
        const slot = slotAt(vp)
        if (slot >= 0 && slot !== timer.index)
            App.moveTimer(timer.group, timer.index, slot)
    }

    onActiveChanged: {
        const layer = Ui.dragLayer
        if (active) {
            const origin = visual.mapToItem(null, 0, 0)
            const s = centroid.scenePosition
            timer.grabOffset = Qt.point(s.x - origin.x, s.y - origin.y)
            const p = visual.mapToItem(layer, 0, 0)
            visual.anchors.fill = undefined
            visual.parent = layer
            visual.x = p.x
            visual.y = p.y
            timer.dragging = true
            return
        }
        const drop = visual.Drag.target
        timer.dragging = false
        visual.parent = timer
        visual.anchors.fill = timer
        if (drop && drop.groupIndex !== undefined && drop.groupIndex !== timer.group) {
            const from = timer.group, row = timer.index, to = drop.groupIndex
            Qt.callLater(() => App.moveTimerToGroup(from, row, to))
        }
    }
    onCentroidChanged: if (active) follow()
}
