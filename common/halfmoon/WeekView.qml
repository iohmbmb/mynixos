import QtQuick
import Quickshell
import "lib/logic.js" as Logic

// Seven days with their hours. Drag over an empty spot to make an event, drag
// one of yours to move it, or its lower edge to change when it ends.
Item {
    id: root
    property date chosen: new Date()
    property date today: new Date()
    property var draft: null           // an event that is being made
    property color shade: Theme.accent // of the next one
    signal picked(int day)
    signal made(int day, int minutes, int end)
    signal opened(string id, int day)
    signal moved(string id, int from, int day, int minutes, int end)

    readonly property int monday: { const n = Logic.dayNumber(Logic.key(chosen)); return n - (n + 3) % 7; }
    readonly property real hour: 42
    readonly property real wide: (width - 48) / 7
    function dayAt(i) { return Logic.dayKey(monday + i); }
    function snap(y) { return Math.round(y / hour * 4) * 15; }
    function clamp(a, x, b) { return Math.max(a, Math.min(b, x)); }

    Row {
        id: names
        x: 48
        Repeater {
            model: 7
            Press {
                id: head
                required property int index
                readonly property int day: root.dayAt(index)
                readonly property bool now: day === Logic.key(root.today)
                width: root.wide
                height: 26
                onClicked: root.picked(day)
                Rectangle { anchors.centerIn: parent; width: called.implicitWidth + 18; height: 24; radius: 8; color: head.now ? Theme.accent : "transparent"; border.width: !head.now && head.day === Logic.key(root.chosen) ? 2 : 0; border.color: Theme.accent }
                Label { id: called; anchors.centerIn: parent; font.pixelSize: Theme.px(13); font.weight: head.now ? Font.Bold : Font.Medium; color: head.now ? Theme.ink : Theme.text; text: Logic.weekdays[head.index].slice(0, 3) + " " + head.day % 100 }
            }
        }
    }
    // What lasts all day
    Row {
        id: whole
        x: 48
        y: 30
        Repeater {
            model: 7
            Column {
                id: pile
                required property int index
                readonly property int day: root.dayAt(index)
                width: root.wide
                spacing: 2
                Repeater {
                    model: Agenda.on(Logic.dateOf(pile.day)).filter(e => e.minutes < 0).slice(0, 3)
                    Press {
                        id: bar
                        required property var modelData
                        width: pile.width - 4
                        height: 20
                        radius: 6
                        idle: Agenda.paint(modelData)
                        onClicked: modelData.own ? root.opened(modelData.id, pile.day) : root.picked(pile.day)
                        Label { x: 6; width: parent.width - 10; height: parent.height; font.pixelSize: Theme.px(12); font.weight: Font.DemiBold; color: Theme.ink; elide: Text.ElideRight; text: bar.modelData.title }
                    }
                }
            }
        }
    }

    Flickable {
        id: page
        y: 34 + whole.implicitHeight
        width: parent.width
        height: parent.height - y
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        contentWidth: width
        contentHeight: 24 * root.hour + 8
        Component.onCompleted: contentY = 7 * root.hour

        Repeater {
            model: 24
            Item {
                id: line
                required property int index
                y: index * root.hour
                width: page.width
                height: root.hour
                Rectangle { x: 48; width: parent.width - 48; height: 1; color: Theme.raised }
                Label { visible: line.index > 0; width: 42; y: -8; horizontalAlignment: Text.AlignRight; mono: true; font.pixelSize: Theme.px(11); color: Theme.dim; text: Agenda.clock(line.index * 60).replace(/:00 /, " ") }
            }
        }
        Repeater {
            model: 6
            Rectangle { required property int index; x: 48 + (index + 1) * root.wide - 2; width: 1; height: 24 * root.hour; color: Theme.raised }
        }
        MouseArea {
            id: paper
            Finger { id: finger }
            x: 48
            width: root.wide * 7
            height: 24 * root.hour
            property bool byMouse: false
            property int col: -1
            property int from: 0
            property int to: 0
            preventStealing: byMouse
            onPressed: mouse => {
                byMouse = !finger.active;
                col = root.clamp(0, Math.floor(mouse.x / root.wide), 6);
                from = root.clamp(0, Math.floor(mouse.y / root.hour * 2) * 30, 1410);
                to = Math.min(1440, from + 60);
            }
            onPositionChanged: mouse => {
                if (byMouse && col >= 0 && Math.abs(mouse.y / root.hour * 60 - from) > 20)
                    to = root.clamp(from + 15, root.snap(mouse.y), 1440);
            }
            onReleased: {
                if (col >= 0)
                    root.made(root.dayAt(col), from, to);
                col = -1;
            }
            onCanceled: col = -1
        }
        // The one you are drawing, and then the one in the editor
        Rectangle {
            readonly property int day: root.draft ? Logic.dayNumber(root.draft.day) - root.monday : -1
            readonly property int col: paper.col >= 0 ? paper.col : root.draft && root.draft.minutes >= 0 && day >= 0 && day < 7 ? day : -1
            readonly property int from: paper.col >= 0 ? paper.from : root.draft?.minutes ?? 0
            readonly property int to: paper.col >= 0 ? paper.to : root.draft?.end ?? 0
            visible: col >= 0
            z: 3
            x: 48 + col * root.wide + 1
            y: from / 60 * root.hour + 1
            width: root.wide - 5
            height: Math.max(18, (to - from) / 60 * root.hour - 2)
            radius: 7
            opacity: 0.75
            color: root.draft && paper.col < 0 ? Agenda.shade(Agenda.tagOf(root.draft.tag).colour) : root.shade
            Label { x: 6; y: 3; width: parent.width - 10; font.pixelSize: Theme.px(12); color: Theme.ink; elide: Text.ElideRight; text: Agenda.span(parent.from, parent.to) }
        }
        Repeater {
            model: 7
            Item {
                id: column
                required property int index
                readonly property int day: root.dayAt(index)
                x: 48 + index * root.wide
                Repeater {
                    model: Logic.lanes(Agenda.on(Logic.dateOf(column.day)).filter(e => e.minutes >= 0))
                    Rectangle {
                        id: block
                        required property var modelData
                        readonly property var event: modelData.event
                        readonly property int ends: event.end > event.minutes ? event.end : Math.min(1440, event.minutes + 60)
                        property int days: 0       // how far you dragged it
                        property int by: 0
                        property int longer: 0
                        readonly property int from: event.minutes + by
                        readonly property int to: ends + by + longer
                        readonly property real slot: (root.wide - 4) / modelData.lanes
                        z: hand.held ? 5 : 1
                        x: days * root.wide + modelData.lane * slot + 1
                        y: from / 60 * root.hour + 1
                        width: slot - 1
                        height: Math.max(18, (to - from) / 60 * root.hour - 2)
                        radius: 7
                        clip: true
                        color: Agenda.paint(event)
                        Label { x: 6; y: 3; width: parent.width - 9; font.pixelSize: Theme.px(12); font.weight: Font.Bold; color: Theme.ink; elide: Text.ElideRight; text: block.event.title }
                        Label { x: 6; y: 19; width: parent.width - 9; visible: parent.height > 34; font.pixelSize: Theme.px(11); color: Theme.ink; elide: Text.ElideRight; text: Agenda.span(block.from, block.to) }
                        MouseArea {
                            id: hand
                            Finger { id: touch }
                            anchors.fill: parent
                            enabled: block.event.own
                            property bool byMouse: false
                            property bool held: false
                            property bool edge: false
                            property var at: null
                            preventStealing: byMouse
                            hoverEnabled: true
                            cursorShape: mouseY > height - 8 ? Qt.SizeVerCursor : Qt.PointingHandCursor
                            onPressed: mouse => {
                                byMouse = !touch.active;
                                edge = mouse.y > height - 8;
                                at = mapToItem(root, mouse.x, mouse.y);
                            }
                            onPositionChanged: mouse => {
                                if (!at || !byMouse)
                                    return;
                                const p = mapToItem(root, mouse.x, mouse.y);
                                if (!held && Math.hypot(p.x - at.x, p.y - at.y) < 6)
                                    return;
                                held = true;
                                const m = root.snap(p.y - at.y);
                                if (edge) {
                                    block.longer = root.clamp(15 - (block.ends - block.event.minutes), m, 1440 - block.ends);
                                } else {
                                    block.by = root.clamp(-block.event.minutes, m, 1440 - block.ends);
                                    block.days = root.clamp(-column.index, Math.round((p.x - at.x) / root.wide), 6 - column.index);
                                }
                            }
                            onReleased: {
                                const was = held;
                                const to = [block.event.id, column.day, root.dayAt(column.index + block.days), block.from, block.to];
                                const still = block.days === 0 && block.by === 0 && block.longer === 0;
                                let go = null;
                                if (!was)
                                    go = () => root.opened(to[0], to[1]);
                                else if (!still)
                                    go = () => root.moved(to[0], to[1], to[2], to[3], to[4]);
                                stop();
                                if (go)
                                    go();
                            }
                            onCanceled: stop()
                            function stop() {
                                held = false;
                                at = null;
                                block.days = 0;
                                block.by = 0;
                                block.longer = 0;
                            }
                        }
                    }
                }
            }
        }
        // Now
        SystemClock { id: clock; precision: SystemClock.Minutes }
        Rectangle {
            readonly property int day: Logic.dayNumber(Logic.key(clock.date)) - root.monday
            visible: day >= 0 && day < 7
            z: 4
            x: 48 + day * root.wide
            y: (clock.date.getHours() + clock.date.getMinutes() / 60) * root.hour
            width: root.wide - 4
            height: 2
            color: Theme.warn
        }
    }
}
