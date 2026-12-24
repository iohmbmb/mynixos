pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import "lib/logic.js" as Logic

// Resolution, size and place of each screen. What you keep is remembered for
// exactly this set of screens, and comes back whenever they are together again.
Singleton {
    id: root

    property var list: []              // as they are now
    property var draft: []             // as you are arranging them
    property string main: Ui.mainScreen
    property bool known: false
    readonly property string key: list.map(s => s.key).sort().join(" + ")
    readonly property var saved: Settings.screens[key] ?? null
    readonly property bool changed: known && (main !== Ui.mainScreen || draft.some(d => {
        const s = list.find(x => x.name === d.name);
        return !s || differs(s, d);
    }))

    function differs(a, b) {
        if (a.off || b.off)
            return a.off !== b.off;
        return a.pw !== b.pw || a.ph !== b.ph || Math.abs(a.rate - b.rate) > 0.6 || Math.abs(a.scale - b.scale) > 0.01
            || a.turn !== b.turn || Math.abs(a.x - b.x) > 1 || Math.abs(a.y - b.y) > 1;
    }
    // How big it is for your windows.
    function sized(s) {
        const flat = s.turn % 2 === 0;
        return Object.assign({}, s, { w: Math.round((flat ? s.pw : s.ph) / s.scale), h: Math.round((flat ? s.ph : s.pw) / s.scale) });
    }
    function arranged(all, moved) {
        const on = Logic.arrange(all.filter(s => !s.off).map(sized), moved);
        return all.map(s => on.find(o => o.name === s.name) ?? s);
    }
    function change(name, what) {
        const next = draft.map(s => s.name === name ? Object.assign({}, s, what) : s);
        // One has to stay on, or you would see nothing.
        if (next.every(s => s.off))
            return;
        draft = arranged(next, name);
        if (draft.some(s => s.name === main && s.off))
            main = draft.find(s => !s.off).name;
    }
    function forget() {
        draft = list.slice();
        main = Ui.mainScreen;
    }

    // ---- Trying it out: it goes back by itself unless you say it is fine.
    property int trial: 0
    property var past: []
    function tryOut() {
        past = list.slice();
        send(draft);
        trial = 15;
        soon.restart();
    }
    function keep() {
        trial = 0;
        const find = s => ({ key: s.key, off: s.off, pw: s.pw, ph: s.ph, rate: s.rate, scale: s.scale, turn: s.turn, x: s.x, y: s.y, main: s.name === main });
        Settings.screens = Object.assign({}, Settings.screens, { [key]: draft.map(find) });
        Settings.mainScreen = main;
        soon.restart();
    }
    function goBack() {
        trial = 0;
        send(past);
        main = Ui.mainScreen;
        soon.restart();
    }
    function forgetSaved() {
        const all = Object.assign({}, Settings.screens);
        delete all[key];
        Settings.screens = all;
        Settings.mainScreen = "";
    }
    Timer {
        running: root.trial > 0
        interval: 1000
        repeat: true
        onTriggered: if (root.trial > 1) root.trial--; else root.goBack()
    }

    function send(all) {
        // Those that are on go first, so there is always one that shows something.
        run(all.slice().sort((a, b) => a.off - b.off).map(Logic.screenRule).filter(r => r));
    }
    function run(rules) {
        if (rules.length === 0)
            return;
        if (Hyprland.usingLua)
            Quickshell.execDetached(["hyprctl", "eval", rules.map(r => r.lua).join(" ")]);
        else
            Quickshell.execDetached(["hyprctl", "--batch", rules.map(r => r.classic).join(" ; ")]);
    }

    // ---- What is connected
    property int watchers: 0           // the window is open
    property bool restore: false
    function look() { reader.running = true; }
    Timer { id: soon; interval: 900; onTriggered: root.look() }
    // A screen came or went, or Hyprland read its own settings again.
    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (!/^(monitoradded|monitorremoved|configreloaded)$/.test(event.name))
                return;
            root.restore = true;
            settle.restart();
        }
    }
    Component.onCompleted: {
        restore = true;
        settle.restart();
    }
    Timer { id: settle; interval: 1500; onTriggered: root.look() }

    Process {
        id: reader
        command: ["hyprctl", "-j", "monitors", "all"]
        stdout: StdioCollector { onStreamFinished: root.read(text) }
    }
    function read(text) {
        let raw;
        try { raw = JSON.parse(text); } catch (e) { return; }
        raw = raw.filter(m => /^[\w-]+$/.test(m.name) && !/^(FALLBACK|HEADLESS)/.test(m.name));
        const same = d => raw.filter(m => m.description === d).length > 1;
        const old = JSON.stringify(list);
        const now = raw.map(m => {
            const modes = Logic.modes(m.availableModes);
            const best = modes[0] ?? { w: 1920, h: 1080, rates: [60] };
            // One that is off has no size of its own to tell.
            return sized({
                name: m.name, key: (m.description || m.name) + (same(m.description) ? " " + m.name : ""),
                about: [m.make, m.model].filter(x => x).join(" ") || m.name, inside: /^(eDP|LVDS|DSI)/.test(m.name),
                off: !!m.disabled, pw: m.width || best.w, ph: m.height || best.h, rate: m.refreshRate || best.rates[0],
                scale: m.scale > 0 ? m.scale : 1, turn: m.transform ?? 0, x: m.x ?? 0, y: m.y ?? 0, modes: modes
            });
        });
        const fresh = !known || JSON.stringify(now) !== old;
        list = now;
        known = true;
        if (fresh && trial === 0)
            forget();
        if (restore && trial === 0 && now.length > 0)
            bringBack();
        restore = false;
    }

    property int tries: 0
    Timer { id: calm; interval: 20000; onTriggered: root.tries = 0 }
    function bringBack() {
        const set = saved;
        if (!set) {
            // The only one left may still be off from the last arrangement.
            if (list.every(s => s.off))
                run(list.map(s => ({ lua: 'hl.monitor({ output = "' + s.name + '", disabled = false, mode = "preferred", position = "auto", scale = "auto" })',
                    classic: "keyword monitor " + s.name + ",preferred,auto,auto" })));
            return;
        }
        const wanted = list.map(s => {
            const m = set.find(x => x.key === s.key);
            // A tablet turns its own picture, see Touch.qml.
            return Object.assign({}, s, m, s.inside && Touch.tablet ? { turn: s.turn } : {});
        });
        const first = wanted.find(s => s.main);
        if (first)
            Settings.mainScreen = first.name;
        // If Hyprland will not have it, it is not asked for ever.
        if (tries < 2 && list.some((s, i) => differs(s, wanted[i]))) {
            tries++;
            calm.restart();
            send(wanted);
            soon.restart();
        }
    }
}
