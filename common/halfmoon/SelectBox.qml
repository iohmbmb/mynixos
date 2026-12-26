import QtQuick
import "lib/logic.js" as Logic

// Drag over the empty parts of Files to select what the box touches. It lies
// under the files, inside the list, so it scrolls along with them.
MouseArea {
    id: root
    property var list: null            // the GridView
    property int count: 0
    property int across: 1
    property bool rows: false
    property bool several: true        // more than one may be picked
    signal began(bool adding)
    signal swept(var indexes)
    signal ended()
    signal tapped(int index, string how)      // -1 for an empty spot
    signal opened(int index)
    signal menu(int index, real x, real y)

    x: list.contentX
    y: list.contentY
    z: -1
    width: list.width
    height: list.height
    acceptedButtons: Qt.LeftButton | Qt.RightButton

    // A finger scrolls the list instead.
    property bool mouse: false
    preventStealing: mouse
    property bool on: false
    property var from: null            // in the list, not on the screen
    property var to: null
    property real nearX: 0
    property real nearY: 0
    function at(px, py) { return list.indexAt(px + x, py + y); }
    function how(m) { return m & Qt.ControlModifier ? "add" : m & Qt.ShiftModifier ? "range" : "one"; }
    function follow() {
        to = { x: Math.max(0, Math.min(width, nearX)) + x, y: Math.max(0, Math.min(height, nearY)) + y };
        swept(Logic.swept(count, across, list.cellWidth, list.cellHeight, rows ? 1 : 12, from, to));
    }
    function stop() {
        if (on)
            ended();
        on = false;
        from = null;
    }

    onPressed: e => {
        mouse = e.source === Qt.MouseEventNotSynthesized;
        from = mouse && several && e.button === Qt.LeftButton ? { x: e.x + x, y: e.y + y } : null;
    }
    onPositionChanged: e => {
        nearX = e.x;
        nearY = e.y;
        if (!from)
            return;
        if (!on) {
            if (Math.hypot(e.x + x - from.x, e.y + y - from.y) < 6)
                return;
            to = from;
            on = true;
            began((e.modifiers & (Qt.ControlModifier | Qt.ShiftModifier)) !== 0);
        }
        follow();
    }
    // It also counts as a click when the button comes up, so that one is ignored.
    property bool was: false
    onReleased: {
        was = on;
        stop();
    }
    onCanceled: stop()
    onClicked: e => {
        if (was) {
            was = false;
            return;
        }
        const i = at(e.x, e.y);
        if (e.button === Qt.RightButton) {
            const p = mapToItem(null, e.x, e.y);
            menu(i, p.x, p.y);
        } else {
            tapped(i, how(e.modifiers));
        }
    }
    onDoubleClicked: e => {
        const i = at(e.x, e.y);
        if (e.button === Qt.LeftButton && i >= 0 && how(e.modifiers) === "one")
            opened(i);
    }

    // At the upper or lower edge the list moves on.
    Timer {
        running: root.on && (root.nearY < 24 || root.nearY > root.height - 24)
        interval: 16
        repeat: true
        onTriggered: {
            const by = root.nearY < 24 ? root.nearY - 24 : root.nearY - root.height + 24;
            const most = Math.max(0, root.list.contentHeight - root.list.height);
            const next = Math.max(0, Math.min(most, root.list.contentY + Math.max(-26, Math.min(26, by * 0.5))));
            if (next === root.list.contentY)
                return;
            root.list.contentY = next;
            root.follow();
        }
    }
}
