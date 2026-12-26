pragma Singleton
import QtQuick
import Quickshell
import "lib/den.js" as Rooms

// Work, then a break, and again. Silent while you work.
Singleton {
    id: root

    // { phase: work or rest, until, left (while paused), round, quiet }
    readonly property var state: Settings.focus
    readonly property bool on: (state.phase ?? "") !== ""
    readonly property bool resting: state.phase === "rest"
    readonly property bool paused: on && (state.left ?? 0) > 0
    readonly property int round: state.round ?? 1
    readonly property int work: Settings.focusTimes.work ?? 25
    readonly property int rest: Settings.focusTimes.rest ?? 5
    readonly property int longRest: Settings.focusTimes.longRest ?? 15
    readonly property int rounds: 4    // then a long break

    property real now: Date.now()
    readonly property int seconds: !on ? work * 60 : Math.max(0, Math.round((paused ? state.left : state.until - now) / 1000))
    readonly property string clock: Math.floor(seconds / 60) + ":" + String(seconds % 60).padStart(2, "0")
    readonly property string brief: seconds >= 60 ? Math.ceil(seconds / 60) + " min" : seconds + " s"
    readonly property string mood: !on ? "ready" : paused ? "sleep" : resting ? "happy" : "ready"
    readonly property string words: !on ? "Ready when you are" : paused ? "Paused" : resting ? (round % rounds === 0 ? "A long break. Go for a walk" : "Take a break") : "Round " + round + ". I am keeping quiet"
    readonly property string short_: !on ? "Ready when you are" : paused ? "Paused" : resting ? "Take a break" : "Round " + round
    function length(phase, n) { return (phase === "work" ? work : n % rounds === 0 ? longRest : rest) * 60000; }

    function set(what) { Settings.focusTimes = Object.assign({}, Settings.focusTimes, what); }
    function start(minutes) {
        if (minutes)
            set({ work: Math.max(1, Math.min(180, Math.round(minutes))) });
        if (on)
            hush(false);
        enter("work", 1);
    }
    function enter(phase, n) {
        now = Date.now();
        Settings.focus = { phase: phase, until: now + length(phase, n), left: 0, round: n, quiet: false };
        hush(phase === "work");
    }
    // Silent mode is only switched off again if it was this that switched it on.
    function hush(yes) {
        if (yes && !Settings.silent) {
            Settings.silent = true;
            Settings.focus = Object.assign({}, state, { quiet: true });
        } else if (!yes && state.quiet) {
            Settings.silent = false;
            Settings.focus = Object.assign({}, state, { quiet: false });
        }
    }
    function pause() {
        if (!on)
            return;
        now = Date.now();
        if (paused) {
            Settings.focus = Object.assign({}, state, { until: now + state.left, left: 0 });
            hush(!resting);
        } else {
            Settings.focus = Object.assign({}, state, { left: Math.max(1000, state.until - now) });
            hush(false);
        }
    }
    function stop() {
        hush(false);
        Settings.focus = {};
    }
    function next(told) {
        const n = round;
        if (resting) {
            if (told)
                Reminders.ring("focus", "Back to work", "Round " + (n + 1) + ", " + work + " min", () => Ui.denWindow = true);
            enter("work", n + 1);
        } else {
            hush(false);
            enter("rest", n);
            // Only a round that ran to its end counts for the den.
            if (told) {
                Pal.finished();
                const gift = Rooms.things.find(t => t.n === Pal.rounds);
                Reminders.ring("focus", "Time for a break", Math.round(length("rest", n) / 60000) + " min. Well done" + (gift ? ". New in " + Pal.name + "'s den: " + gift.name.toLowerCase() : ""), () => Ui.denWindow = true);
            }
        }
    }
    Timer {
        running: root.on && !root.paused
        interval: 1000
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            root.now = Date.now();
            if (root.now < root.state.until)
                return;
            // The computer slept or was off through all of it: that was the end.
            if (root.now - root.state.until > 600000)
                root.stop();
            else
                root.next(true);
        }
    }
}
