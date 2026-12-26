pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.UPower
import "lib/den.js" as Rooms

// When Nival comes out for a walk, and what its den holds. How it walks is in
// lib/walk.js, and what you see of it in Stroll.qml.
Singleton {
    id: root

    readonly property string name: Persona.named ? Persona.name : "Nival"
    readonly property bool there: Settings.mascot !== "none"
    readonly property bool walks: there && Settings.strolls !== "never"
    property bool out: false
    property string screen: ""         // where it is out
    property var how: ({})             // { nap, called, ball }
    property bool away: false          // nobody has touched anything for a while
    property string word: ""           // why it did not come
    // It never gets between you and something you opened.
    readonly property bool hidden: Ui.panel !== "" || Ui.assistant || Ui.quick || Ui.overview !== "" || Ui.locked || Touch.keyboardUp
    readonly property bool working: Focus.on && !Focus.resting && !Focus.paused
    onHiddenChanged: if (hidden) out = false
    onThereChanged: if (!there) out = false

    // Where the bar is on each screen, told by Overlay.qml: name -> { left, right, moon: { x, w, h } }
    property var bars: ({})
    function place(name, what) { bars[name] = what; }

    function come(what) {
        if (out || hidden || !there || News.here)
            return;
        word = "";
        how = what ?? {};
        screen = Ui.focusedScreen();
        out = true;
    }
    // You asked for it, so it comes whatever the time is.
    function call(ball) {
        if (out)
            return;
        come({ called: true, ball: !!ball });
    }
    function home() { out = false; }
    function refuse(why) {
        word = why;
        out = false;
    }

    Timer {
        id: walk
        running: root.walks && !root.out
        interval: 300000
        repeat: true
        onRunningChanged: if (running) root.wait()
        onTriggered: {
            root.wait();
            if (!root.away && !root.working && !Settings.silent && !UPower.onBattery)
                root.come();
        }
    }
    function wait() { walk.interval = Math.round((Settings.strolls === "often" ? 1.5 + Math.random() * 2 : 5 + Math.random() * 5) * 60000); }

    // You left: it naps on a window until you are back.
    onAwayChanged: if (away && walks && Settings.naps && !UPower.onBattery) come({ nap: true })

    // It celebrates a break with you.
    readonly property bool pause: Focus.on && Focus.resting
    onPauseChanged: if (pause && walks && !away) soon.restart()
    Timer { id: soon; interval: 6000; onTriggered: if (root.pause) root.come() }

    // ---- The den: { rounds, spots: { rug: 90 } }
    readonly property int rounds: Settings.den.rounds ?? 0
    readonly property var next: Rooms.next(rounds)
    readonly property string until: !next ? "The den is complete" : (next.n - rounds === 1 ? "One more round" : next.n - rounds + " more rounds") + " until the " + next.name.toLowerCase()
    readonly property real progress: {
        const have = Rooms.has(rounds);
        const from = have.length > 0 ? have[have.length - 1].n : 0;
        return next ? (rounds - from) / (next.n - from) : 1;
    }
    property string gift: ""           // what just arrived, until you have seen it
    function finished() {
        Settings.den = Object.assign({}, Settings.den, { rounds: rounds + 1 });
        const g = Rooms.things.find(t => t.n === rounds);
        if (g)
            gift = g.name.toLowerCase();
    }
    function put(id, x) { Settings.den = Object.assign({}, Settings.den, { spots: Object.assign({}, Settings.den.spots, { [id]: Math.round(x) }) }); }
}
