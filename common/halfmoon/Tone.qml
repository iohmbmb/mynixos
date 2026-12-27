pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire
import "lib/tone.js" as Curve

// The tone of everything you hear. PipeWire does the filtering, in a small
// process of its own that only runs while the tone is not flat, see lib/tone.conf.
Singleton {
    id: root

    readonly property var knobs: Curve.clean(Settings.tone)     // decibels, from low to high notes
    readonly property bool flat: !knobs.some(v => v)
    // The curve as it is really heard, for the graph.
    readonly property var line: {
        const gains = Curve.gainsFor(knobs);
        return Array.from({ length: 97 }, (_, i) => Curve.lift(Curve.heard(gains, Curve.noteAt(i / 96))));
    }
    readonly property var presets: Object.keys(Curve.PRESETS)
    property bool broken: false        // the filter does not start on this computer

    function put(index, v) {
        const all = knobs.slice();
        all[index] = v;
        keep(all);
    }
    function use(name) { keep(Curve.PRESETS[name].slice()); }
    function isOn(name) { return knobs.join() === Curve.PRESETS[name].join(); }
    function keep(all) {
        const next = Curve.clean(all);
        if (next.join() === knobs.join())
            return;
        Settings.tone = next;
        if (broken && wanted) {
            broken = false;
            filter.falls = 0;
            filter.running = true;
        }
    }

    // Starting and stopping can click, so while the mixer is open it stays.
    property bool lingers: false
    readonly property bool wanted: !flat || lingers
    onFlatChanged: if (!flat && Ui.mixerWindow) lingers = true
    onWantedChanged: wanted ? filter.running = true : (filter.running = false)
    Component.onCompleted: if (wanted) filter.running = true
    Connections {
        target: Ui
        function onMixerWindowChanged() { root.lingers = Ui.mixerWindow && !root.flat; }
    }

    Process {
        id: filter
        property int falls: 0
        property real since: 0
        // setpriv: should the shell ever crash, the filter goes with it.
        command: ["setpriv", "--pdeathsig", "TERM", "pipewire", "-c", Quickshell.shellPath("lib/tone.conf")]
        onStarted: since = Date.now()
        onExited: {
            if (!root.wanted)
                return;
            falls = Date.now() - since > 60000 ? 1 : falls + 1;
            if (falls < 5)
                again.restart();
            else
                root.broken = true;
        }
    }
    Timer {
        id: again
        interval: 3000
        onTriggered: if (root.wanted) filter.running = true
    }

    // Tells the running filter what to do, once it is there and at every change.
    readonly property var node: Pipewire.nodes.values.find(n => n.name === "halfmoon-tone") ?? null
    onNodeChanged: tell()
    onKnobsChanged: tell()
    function tell() {
        if (!node)
            return;
        if (teller.running) {
            teller.stale = true;
            return;
        }
        teller.stale = false;
        teller.command = ["pw-cli", "set-param", String(node.id), "Props", Curve.controls(knobs)];
        teller.running = true;
    }
    Process {
        id: teller
        property bool stale: false
        onExited: if (stale) root.tell()
    }
}
