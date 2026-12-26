import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import "lib/walk.js" as Walk

// Nival out on your desktop. This window only exists while it is out, and only
// Nival and its snowball take clicks. Everything else goes to your windows.
PanelWindow {
    id: win

    readonly property string name: Pal.screen
    screen: Quickshell.screens.find(s => s.name === name) ?? Quickshell.screens[0]
    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.namespace: "halfmoon-nival"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    mask: Region {
        Region { item: view.door ? null : body }
        Region { item: snowball }
    }

    readonly property var me: Walk.create()
    property var world: null
    property int tick: 0               // goes up whenever something moved
    property bool begun: false
    property real last: 0

    // ---- What it can stand on. Never over the window you are using, except on
    // top of that window itself.
    function look() {
        const monitor = Hyprland.monitors.values.find(m => m.name === name);
        const bar = Pal.bars[name];
        if (!monitor || !bar || width < 100 || height < 100)
            return null;
        const facts = monitor.lastIpcObject ?? {};
        const here = monitor.activeWorkspace?.id;
        const cell = body.cell;
        const tall = 27 * cell;
        const all = Hyprland.toplevels.values.filter(w => w.workspace?.id === here && w.lastIpcObject?.size && !w.lastIpcObject.hidden).map(w => {
            const f = w.lastIpcObject;
            return { id: String(w.address ?? f.address), x: f.at[0] - (facts.x ?? 0), y: f.at[1] - (facts.y ?? 0), w: f.size[0], h: f.size[1],
                floating: !!f.floating, full: Number(f.fullscreen ?? 0), used: w === Hyprland.activeToplevel };
        });
        if (all.some(w => w.full > 1))
            return { full: true };
        const large = all.filter(w => w.full === 1);
        const seen = large.length > 0 ? large : all;
        const lands = [];

        // The row under the bar: the tops of your tiled windows, between the
        // buttons and the half moon.
        const row = seen.filter(w => (!w.floating || w.full === 1) && w.y < Theme.reserved + 60 && w.y > 20).sort((a, b) => a.x - b.x);
        const joined = [];
        for (const w of row) {
            const end = joined[joined.length - 1];
            if (end && w.x - end.b < 60 && Math.abs(w.y - end.y) < 20)
                end.b = Math.max(end.b, w.x + w.w);
            else
                joined.push({ a: w.x, b: w.x + w.w, y: w.y });
        }
        const gaps = [{ id: "left", a: bar.left + 6, b: bar.moon.x }, { id: "right", a: bar.moon.x + bar.moon.w, b: bar.right - 6 }];
        for (const g of gaps)
            joined.forEach((j, i) => {
                const a = Math.max(g.a, j.a), b = Math.min(g.b, j.b);
                if (b - a > 34 * cell)
                    lands.push({ id: g.id + i, x: a, y: j.y, w: b - a, top: true, rest: true });
            });

        const apart = (w, x, y, wide, high) => x >= w.x + w.w || x + wide <= w.x || y >= w.y + w.h || y + high <= w.y;
        for (const w of seen.filter(w => w.floating && w.full === 0)) {
            const a = Math.max(0, w.x), b = Math.min(width, w.x + w.w);
            if (b - a < 34 * cell || w.y < Theme.reserved + tall || w.y > height - 10)
                continue;
            const free = seen.every(o => o === w || !o.used || apart(o, a, w.y - tall, b - a, tall + 4));
            lands.push({ id: w.id, x: a, y: w.y, w: b - a, top: false, rest: free });
        }
        return { w: width, h: height, cell: cell, lands: lands, moon: bar.moon, open: seen.length === 0 };
    }
    function move() {
        const now = Date.now();
        const next = look();
        if (next && next.full) {
            Pal.refuse("There is something in full screen.");
            return;
        }
        if (!next)
            return;
        world = next;
        if (!begun) {
            begun = true;
            last = now;
            if (!Walk.start(me, world, Pal.how.nap && !Pal.away ? {} : Pal.how)) {
                Pal.home();
                return;
            }
        }
        let dt = Math.min(0.1, (now - last) / 1000);
        last = now;
        for (; dt > 0; dt -= 0.012)
            Walk.step(me, world, Math.min(dt, 0.012));
        if (Pal.how.ball && ["stand", "walk", "sit"].includes(me.state) && !me.door && Walk.snowball(me, world))
            Pal.how = { called: true };
        tick++;
        if (me.state === "gone")
            Pal.home();
    }
    // Slow while it only stands there, so it costs next to nothing.
    readonly property bool lively: tick >= 0 && (!begun || ["walk", "jump", "fall", "held"].includes(me.state) || me.bits.length > 0 || (me.ball !== null && !me.ball.rest))
    Timer {
        id: clock
        running: ready.done
        interval: win.lively ? 16 : 150
        repeat: true
        onTriggered: win.move()
    }
    // Hyprland does not tell when a window moves, so it is asked while it matters.
    Timer {
        running: true
        interval: win.tick >= 0 && win.me.state !== "sleep" && win.me.on !== "" && !win.world?.lands.find(l => l.id === win.me.on)?.top ? 250 : 1000
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            Hyprland.refreshToplevels();
            if (!ready.done)
                Hyprland.refreshMonitors();
        }
    }
    Timer { id: ready; property bool done: false; running: true; interval: 400; onTriggered: done = true }
    Connections {
        target: Pal
        function onAwayChanged() {
            if (!Pal.away)
                Walk.wake(win.me);
            else if (Settings.naps && Pal.walks)
                win.me.nap = true;
        }
        // Work begins, so this was enough.
        function onWorkingChanged() { if (Pal.working) win.me.plans = 0; }
    }

    // ---- What you see. Coming home it slips behind the half moon.
    Item {
        id: view
        readonly property bool door: win.tick >= 0 && win.me.door
        readonly property var moon: win.world?.moon ?? { x: 0, w: 0, h: 0 }
        readonly property bool east: win.tick >= 0 && win.me.x > moon.x + moon.w / 2
        x: door && east ? moon.x + moon.w : 0
        width: !door ? parent.width : east ? parent.width - x : moon.x
        height: parent.height
        clip: door

        Mascot {
            id: body
            readonly property string doing: win.tick >= 0 ? win.me.state : "gone"
            visible: doing !== "gone"
            pose: ({ walk: "walk", jump: "walk", fall: "held", held: "held", pet: "pet", stand: "stand", sit: "sit" })[doing] ?? "full"
            mood: doing === "sleep" ? "sleep" : doing === "happy" ? "happy" : "ready"
            way: win.tick >= 0 ? win.me.dir : 0
            fast: win.tick >= 0 && win.me.goal !== null && (win.me.goal.done === "ball" || win.me.goal.done === "give")
            x: win.tick >= 0 ? Math.round(win.me.x - width / 2) - view.x : 0
            // Sitting, its feet hang over the edge.
            y: win.tick >= 0 ? Math.round(win.me.y - cell * (pose === "sit" ? 26 : 28)) : 0

            MouseArea {
                id: hand
                anchors.fill: parent
                enabled: !view.door
                hoverEnabled: true
                acceptedButtons: Qt.LeftButton | Qt.RightButton
                cursorShape: win.me.state === "held" ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                property var from: null
                property bool lifted: false
                property real rubbed: 0
                property real before: 0
                onPressed: mouse => {
                    lifted = false;
                    from = mouse.button === Qt.LeftButton ? mapToItem(null, mouse.x, mouse.y) : null;
                    if (from)
                        throwing.begin(from);
                }
                onPositionChanged: mouse => {
                    const p = mapToItem(null, mouse.x, mouse.y);
                    if (pressedButtons === 0) {
                        // Stroking it works without a click.
                        rubbed += Math.min(40, Math.abs(p.x - before));
                        before = p.x;
                        if (rubbed > 260 && win.me.state !== "pet") {
                            rubbed = 0;
                            win.pet();
                        }
                        return;
                    }
                    if (!from)
                        return;
                    if (!lifted && Math.hypot(p.x - from.x, p.y - from.y) > 8) {
                        lifted = true;
                        Walk.lift(win.me);
                    }
                    if (lifted && win.world) {
                        throwing.follow(p);
                        Walk.carryTo(win.me, win.world, p.x, p.y + 14 * body.cell);
                        win.tick++;
                    }
                }
                onReleased: mouse => {
                    if (lifted) {
                        const v = throwing.speed();
                        Walk.drop(win.me, v.x, v.y);
                        lifted = false;
                    } else if (mouse.button === Qt.RightButton) {
                        win.roll();
                    } else if (from) {
                        win.pet();
                    }
                    from = null;
                    win.tick++;
                }
                onCanceled: {
                    Walk.drop(win.me, 0, 0);
                    lifted = false;
                    from = null;
                }
                // The right button of a touchscreen
                onPressAndHold: mouse => {
                    if (!lifted && from) {
                        from = null;
                        win.roll();
                    }
                }
                onExited: rubbed = 0
            }
        }
    }
    function pet() {
        if (world && Walk.pet(me, world))
            tick++;
    }
    function roll() {
        if (world && Walk.snowball(me, world))
            tick++;
    }

    // How fast your hand was going
    QtObject {
        id: throwing
        property var at: null
        property real when: 0
        property real vx: 0
        property real vy: 0
        function begin(p) {
            at = p;
            when = Date.now();
            vx = 0;
            vy = 0;
        }
        function follow(p) {
            const dt = Math.max(8, Date.now() - when) / 1000;
            vx = vx * 0.6 + (p.x - at.x) / dt * 0.4;
            vy = vy * 0.6 + (p.y - at.y) / dt * 0.4;
            at = p;
            when = Date.now();
        }
        // Held still before letting go: it just falls.
        function speed() { return Date.now() - when > 90 ? { x: 0, y: 0 } : { x: vx, y: vy }; }
    }

    Item {
        id: snowball
        readonly property var ball: win.tick >= 0 ? win.me.ball : null
        readonly property real cell: body.cell
        visible: ball !== null
        width: visible ? 14 * cell : 0
        height: width
        // Read again with every tick: the ball itself is the same object.
        x: win.tick >= 0 && ball ? Math.round((win.me.carry ? win.me.x + win.me.dir * 9 * cell : ball.x) - width / 2) : 0
        y: win.tick >= 0 && ball ? Math.round((win.me.carry ? win.me.y - 7 * cell : ball.y) - height / 2 - 2.5 * cell) : 0
        Repeater {
            model: [[1, 0, 3, 1, 0], [0, 1, 5, 3, 0], [1, 4, 3, 1, 0], [2, 4, 2, 1, 1], [4, 2, 1, 2, 1]]
            Rectangle {
                required property var modelData
                x: (4.5 + modelData[0]) * snowball.cell
                y: (4.5 + modelData[1]) * snowball.cell
                width: modelData[2] * snowball.cell
                height: modelData[3] * snowball.cell
                antialiasing: false
                color: modelData[4] ? "#C4DFEC" : "#FFFFFF"
            }
        }
        MouseArea {
            anchors.fill: parent
            enabled: win.tick >= 0 && !win.me.carry
            cursorShape: pressedButtons ? Qt.ClosedHandCursor : Qt.OpenHandCursor
            property bool taken: false
            onPressed: mouse => {
                taken = false;
                throwing.begin(mapToItem(null, mouse.x, mouse.y));
            }
            onPositionChanged: mouse => {
                const p = mapToItem(null, mouse.x, mouse.y);
                if (!taken && Math.hypot(p.x - throwing.at.x, p.y - throwing.at.y) < 6)
                    return;
                if (!taken) {
                    taken = true;
                    Walk.take(win.me);
                }
                if (!win.me.ball)
                    return;
                throwing.follow(p);
                win.me.ball.x = p.x;
                win.me.ball.y = Math.min(win.height, p.y + 2.5 * snowball.cell);
                win.tick++;
            }
            onReleased: {
                // A plain click throws it for you.
                const v = taken ? throwing.speed() : { x: (win.me.x < win.width / 2 ? 1 : -1) * (400 + Math.random() * 500), y: -500 - Math.random() * 300 };
                Walk.toss(win.me, v.x, v.y);
                taken = false;
                win.tick++;
            }
            onCanceled: {
                Walk.toss(win.me, 0, 0);
                taken = false;
            }
        }
    }

    // Snow and hearts
    Repeater {
        model: 16
        Item {
            id: bit
            required property int index
            readonly property var it: win.tick >= 0 ? win.me.bits[index] ?? null : null
            readonly property bool heart: it?.heart ?? false
            readonly property real cell: body.cell
            visible: it !== null
            x: win.tick >= 0 && it ? Math.round(it.x) : 0
            y: win.tick >= 0 && it ? Math.round(it.y) : 0
            Rectangle { visible: !bit.heart; width: bit.cell; height: bit.cell; color: "#FFFFFF" }
            Repeater {
                model: [[0, 0, 1], [2, 0, 1], [0, 1, 3], [1, 2, 1]]
                Rectangle {
                    required property var modelData
                    visible: bit.heart
                    x: modelData[0] * bit.cell
                    y: modelData[1] * bit.cell
                    width: modelData[2] * bit.cell
                    height: bit.cell
                    color: "#E58E86"
                }
            }
        }
    }
}
