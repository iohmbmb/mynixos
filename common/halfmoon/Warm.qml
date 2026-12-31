pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "lib/warm.js" as Plan

// The warm light: when it is on, and how warm. hyprsunset does the colours.
Singleton {
    id: root

    readonly property string plan: Settings.warmPlan        // hand, sun or hours
    readonly property var sun: Plan.sun(clock.date, Config.latitude, Config.longitude) ?? ({ set: 1260, rise: 420 })
    readonly property int from: plan === "sun" ? sun.set : Plan.wrap(Settings.warmFrom)
    readonly property int to: plan === "sun" ? sun.rise : Plan.wrap(Settings.warmTo)
    readonly property int over: Settings.warmOver           // minutes it takes to come and go
    readonly property int now: clock.hours * 60 + clock.minutes

    readonly property bool due: plan !== "hand" && Plan.inside(now, from, to)
    // The switch against the plan. It holds until the plan changes by itself.
    readonly property var held: plan !== "hand" && Settings.warmHeld.until > clock.date.getTime() ? Settings.warmHeld : null
    readonly property bool on: plan === "hand" ? Settings.nightLight : held ? held.on : due
    readonly property string words: plan === "hand" ? (on ? "On until you switch it off" : "Off until you switch it on")
        : on ? "On until " + label(to) : (due ? "Off for now, on again at " : "Comes on at ") + label(from)

    function label(m) { return Plan.label(m, Config.clock24); }
    function turn(v) {
        if (plan === "hand")
            Settings.nightLight = v;
        else if (v === due)
            Settings.warmHeld = {};
        else
            // Switched on early, it holds until the evening's own light is all there.
            Settings.warmHeld = { on: v, until: clock.date.getTime() + (v ? Plan.wrap(from - now) + over : Plan.wrap(to - now)) * 60000 };
    }
    function follow(name) {
        if (name === "hand")
            Settings.nightLight = on;
        Settings.warmHeld = {};
        Settings.warmPlan = name;
    }
    // New hours, from the curve. Changing those of the sun makes them your own.
    function set(start, end) {
        Settings.warmHeld = {};
        Settings.warmFrom = start;
        Settings.warmTo = end;
        Settings.warmPlan = "hours";
    }

    SystemClock { id: clock; precision: SystemClock.Minutes }

    // From 0 to 1, and it glides there.
    property real trying: -1           // while you drag, to see what you choose
    readonly property real wanted: trying >= 0 ? trying : !on ? 0 : Settings.warmth * (plan === "hand" || held ? 1 : Plan.level(now, from, to, over))
    property real shown: 0
    Behavior on shown { NumberAnimation { duration: 700 } }
    onWantedChanged: shown = wanted
    Component.onCompleted: shown = wanted
    readonly property int kelvin: Math.round(6000 - 3500 * shown)
    onKelvinChanged: tell()

    readonly property bool needed: on || wanted > 0 || shown > 0
    onNeededChanged: sunset.running = needed
    onNowChanged: if (needed) sunset.running = true
    Process {
        id: sunset
        command: ["hyprsunset", "-t", String(root.kelvin)]
        onStarted: settle.restart()
    }
    function tell() {
        settle.restart();
        if (sunset.running && !teller.running) {
            teller.command = ["hyprctl", "hyprsunset", "temperature", String(kelvin)];
            teller.running = true;
        }
    }
    Process { id: teller }
    // Says it once more when all is calm: it may just have started, or been busy.
    Timer {
        id: settle
        interval: 400
        onTriggered: {
            if (!sunset.running)
                return;
            if (teller.running)
                restart();
            else {
                teller.command = ["hyprctl", "hyprsunset", "temperature", String(root.kelvin)];
                teller.running = true;
            }
        }
    }
}
