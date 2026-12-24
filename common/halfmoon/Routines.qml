pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Hyprland
import "lib/logic.js" as Logic

// Named lists of steps. Every step is one of the assistant's own skills, so a
// routine can do nothing the assistant could not do.
Singleton {
    id: root

    readonly property var list: Settings.routines
    readonly property var names: list.map(r => r.name)
    property string running: ""
    property string step: ""

    function exact(name) { return list.find(r => Logic.plainName(r.name) === Logic.plainName(name)) ?? null; }
    function find(name) {
        const wanted = Logic.plainName(name);
        if (wanted === "")
            return exact(name);
        const near = list.filter(r => Logic.plainName(r.name).startsWith(wanted));
        return exact(name) ?? (near.length === 1 ? near[0] : null);
    }
    // Why it cannot be saved, or "".
    function check(name, raw) {
        const steps = Logic.routineSteps(raw);
        if (Logic.oneLine(String(name ?? ""), 30).trim() === "")
            return "the routine needs a name";
        if (steps.length === 0 || steps.length > 20)
            return "it needs between 1 and 20 steps, each { skill, args }";
        for (const s of steps) {
            if (!Skills.steps.includes(s.skill))
                return "\"" + Logic.oneLine(s.skill, 30) + "\" cannot be a step. Possible: " + Skills.steps.join(", ");
            const missing = Skills.all[s.skill].must.filter(k => s.args[k] === undefined || s.args[k] === "");
            if (missing.length > 0)
                return s.skill + " needs " + missing.join(" and ") + " in args";
            if (s.skill === "open_app" && !Skills.windows[String(s.args.name).toLowerCase().trim()] && !Skills.app(s.args.name))
                return "no installed app matches \"" + Logic.oneLine(s.args.name, 40) + "\"";
        }
        return "";
    }
    function words(steps) { return steps.map(s => Skills.known(s.skill) ? Skills.describe(s.skill, s.args) : s.skill); }
    function save(name, steps) {
        const clean = Logic.oneLine(String(name), 30).trim();
        const old = exact(clean);
        Settings.routines = list.filter(r => r !== old).concat([{ name: clean, steps: steps }]);
    }
    function remove(name) { Settings.routines = list.filter(r => r.name !== name); }

    // What is open right now, as a routine.
    function capture(name) {
        const steps = [];
        for (const w of Skills.opened().slice().sort((a, b) => (a.workspace?.id ?? 0) - (b.workspace?.id ?? 0))) {
            const app = Skills.nameOf(w);
            const n = w.workspace?.id ?? 0;
            if (n > 0 && Skills.app(app) && !steps.some(s => s.args.name === app && s.args.workspace === n))
                steps.push({ skill: "open_app", args: { name: app, workspace: n } });
        }
        if (Settings.nightLight)
            steps.push({ skill: "set_switch", args: { what: "night_light", on: true } });
        if (Settings.silent)
            steps.push({ skill: "set_switch", args: { what: "silent", on: true } });
        const here = Hyprland.focusedWorkspace?.id ?? 0;
        if (steps.length > 0 && here > 0)
            steps.push({ skill: "show_workspace", args: { number: here } });
        if (steps.length > 0)
            save(name, steps.slice(0, 20));
        return steps.length > 0;
    }

    // One step after the other. After opening an app it waits for its window,
    // so the next one does not take its workspace.
    property var left: []
    property var failed: []
    property int windows: 0
    function run(name) {
        const one = find(name);
        if (!one || running !== "")
            return false;
        running = one.name;
        failed = [];
        left = one.steps.slice();
        pause.interval = 60;
        pause.restart();
        return true;
    }
    function next() {
        if (left.length === 0) {
            const name = running;
            running = "";
            step = "";
            if (failed.length > 0)
                Notifs.say("play", name + " is ready, but not all of it", failed.join(". "), () => {}, false, true);
            else
                Notifs.say("play", name + " is ready", "", () => {}, true);
            return;
        }
        const s = left[0];
        left = left.slice(1);
        step = Skills.steps.includes(s.skill) ? Skills.describe(s.skill, s.args) : "";
        pause.interval = 150;
        if (step === "") {
            pause.restart();
            return;
        }
        if (s.skill === "open_app") {
            const own = Skills.windows[String(s.args.name).toLowerCase().trim()];
            const entry = own ? null : Skills.app(s.args.name);
            const open = entry && Skills.opened().some(w => Skills.nameOf(w) === entry.name && (!s.args.workspace || w.workspace?.id === Math.round(Number(s.args.workspace))));
            if (open) {
                pause.restart();
                return;
            }
            windows = Skills.opened().length;
        }
        const said = Skills.refused(s.skill, s.args) || Skills.run(s.skill, s.args, () => {});
        if (String(said).startsWith("Error"))
            failed = failed.concat([step + ": " + String(said).slice(7)]);
        else if (s.skill === "open_app" && !Skills.windows[String(s.args.name).toLowerCase().trim()]) {
            arrival.tries = 0;
            arrival.restart();
            return;
        }
        pause.restart();
    }
    Timer { id: pause; interval: 150; onTriggered: root.next() }
    Timer {
        id: arrival
        property int tries: 0
        interval: 200
        repeat: true
        onTriggered: {
            tries++;
            // Up to eight seconds, then it goes on without it.
            if (Skills.opened().length > root.windows || tries > 40) {
                stop();
                pause.interval = 250;
                pause.restart();
            }
        }
    }
}
