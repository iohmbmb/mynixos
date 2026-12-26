import QtQuick
import "lib/logic.js" as Logic

// Everything your mouse or finger does with the files. It lies over them, inside
// the list, so it scrolls along.
// Mouse: drag a file to carry it, or drag from anywhere else for a selection box.
// Finger: the same after holding still for a moment. Moving at once scrolls, and
// letting go again without moving opens the menu.
MouseArea {
    id: root
    property var list: null            // the GridView. Its items tell what is "solid"
    property int count: 0
    property int across: 1
    property bool rows: false
    property bool several: true        // more than one may be picked
    property var carry: index => null  // the paths to take along, null for none
    signal began(bool adding)
    signal swept(var indexes)
    signal ended()
    signal tapped(int index, string how)      // -1 for an empty spot
    signal opened(int index)
    signal menu(int index, real x, real y)

    x: list.contentX
    y: list.contentY
    z: 2
    width: list.width
    height: list.height
    acceptedButtons: Qt.LeftButton | Qt.RightButton

    Finger { id: finger }
    property bool touched: false       // this press is a finger
    property bool held: false          // which has held still
    property string doing: ""          // sweep or carry, once that is decided
    preventStealing: !finger.active || held

    property bool on: false            // the box is there
    property var from: null            // in the list, not on the screen
    property var to: null
    property real nearX: 0
    property real nearY: 0
    function at(px, py) { return list.indexAt(px + x, py + y); }
    function how(m) { return m & Qt.ControlModifier ? "add" : m & Qt.ShiftModifier ? "range" : "one"; }
    // What a drag from here would do.
    function meant(px, py) {
        const i = at(px, py);
        const item = i >= 0 ? list.itemAtIndex(i) : null;
        if (item) {
            const p = mapToItem(item, px, py);
            if (item.solid(p.x, p.y)) {
                ghost.paths = carry(i) ?? [];
                return ghost.paths.length > 0 ? "carry" : "";
            }
        }
        return several ? "sweep" : "";
    }
    function follow() {
        to = { x: Math.max(0, Math.min(width, nearX)) + x, y: Math.max(0, Math.min(height, nearY)) + y };
        swept(Logic.swept(count, across, list.cellWidth, list.cellHeight, rows ? 1 : 12, from, to));
    }
    function stop() {
        wait.stop();
        if (on)
            ended();
        on = false;
        held = false;
        lifted = false;
        doing = "";
        from = null;
        list.interactive = true;
    }

    onPressed: e => {
        was = false;
        touched = finger.active;
        nearX = e.x;
        nearY = e.y;
        from = { x: e.x + x, y: e.y + y };
        if (e.button !== Qt.LeftButton)
            return;
        ghost.how = e.modifiers & Qt.ControlModifier ? "copy" : "move";
        if (touched)
            wait.restart();
        else
            doing = meant(e.x, e.y);
    }
    Timer {
        id: wait
        interval: 350
        onTriggered: {
            root.held = true;
            root.list.interactive = false;
            root.doing = root.meant(root.nearX, root.nearY);
        }
    }
    onPositionChanged: e => {
        nearX = e.x;
        nearY = e.y;
        if (!from)
            return;
        if (on) {
            follow();
            return;
        }
        if (Math.hypot(e.x + x - from.x, e.y + y - from.y) < (touched ? 12 : 6))
            return;
        wait.stop();
        if (touched && !held) {
            from = null;               // it scrolls
        } else if (doing === "sweep") {
            to = from;
            on = true;
            list.interactive = false;
            began((e.modifiers & (Qt.ControlModifier | Qt.ShiftModifier)) !== 0);
            follow();
        } else if (doing === "carry" && touched) {
            lifted = true;
        }
    }
    // It also counts as a click when the button comes up, so that one is ignored.
    property bool was: false
    onReleased: e => {
        was = on || lifted || held || (touched && !from);
        const still = held && !on && !lifted;
        stop();
        if (still)
            showMenu(e.x, e.y);
    }
    onCanceled: stop()
    onClicked: e => {
        if (was)
            was = false;
        else if (e.button === Qt.RightButton)
            showMenu(e.x, e.y);
        else
            tapped(at(e.x, e.y), how(e.modifiers));
    }
    onDoubleClicked: e => {
        const i = at(e.x, e.y);
        if (e.button === Qt.LeftButton && i >= 0 && how(e.modifiers) === "one")
            opened(i);
    }
    function showMenu(px, py) {
        const p = mapToItem(null, px, py);
        menu(at(px, py), p.x, p.y);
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

    // Under your finger, once it has held still long enough
    Rectangle {
        visible: root.held && !root.on && !root.lifted
        x: root.nearX - width / 2
        y: root.nearY - height / 2
        width: 64
        height: 64
        radius: 32
        color: Qt.alpha(Theme.accent, 0.2)
        border.width: 2
        border.color: Theme.accent
    }
    // The box
    Rectangle {
        visible: root.on && root.to !== null
        x: visible ? Math.min(root.from.x, root.to.x) - root.x : 0
        y: visible ? Math.min(root.from.y, root.to.y) - root.y : 0
        width: visible ? Math.abs(root.to.x - root.from.x) : 0
        height: visible ? Math.abs(root.to.y - root.from.y) : 0
        radius: 6
        color: Qt.alpha(Theme.accent, 0.2)
        border.width: 2
        border.color: Theme.accent
    }

    // What you carry. The system takes it, so it can also be dropped in other apps.
    property bool lifted: false        // by a finger. The mouse has "drag" for it
    drag.target: doing === "carry" && !touched ? ghost : null
    drag.threshold: 8
    Item {
        id: ghost
        property var paths: []
        property string how: "move"
        width: 1
        height: 1
        Drag.active: root.drag.active || root.lifted
        Drag.dragType: Drag.Automatic
        Drag.supportedActions: Qt.CopyAction | Qt.MoveAction
        Drag.proposedAction: Qt.MoveAction
        Drag.imageSource: Qt.resolvedUrl("drag.svg")
        Drag.hotSpot.x: 16
        Drag.hotSpot.y: 16
        Drag.mimeData: ({
            "text/uri-list": paths.map(p => Logic.address(p)).join("\r\n") + "\r\n",
            "application/x-halfmoon-files": how
        })
        // The end of it may never reach the MouseArea.
        Drag.onDragFinished: Qt.callLater(root.stop)
    }
}
