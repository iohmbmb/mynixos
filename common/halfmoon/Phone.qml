pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Your phone, through KDE Connect. Its notifications need nothing from here:
// KDE Connect sends them like any other app.
Singleton {
    id: root

    property bool installed: false
    property bool on: false
    property bool known: false
    property var list: []              // { id, name, type, near, paired, asked, asks, code, charge, charging }
    property int watchers: 0
    property string note: ""
    readonly property var mine: list.filter(p => p.paired)
    readonly property var here: mine.filter(p => p.near)
    readonly property var phone: here.find(p => p.type === "phone") ?? here[0] ?? null
    readonly property bool sending: sender.running

    function script(words) { return ["bash", Quickshell.shellPath("scripts/phone.sh")].concat(words); }
    function look() { reader.running = true; }
    function act(what, id) {
        Quickshell.execDetached(script([what].concat(id ? [id] : [])));
        soon.restart();
    }
    function send(paths, id) {
        const to = here.find(p => p.id === id) ?? phone;
        if (!to || paths.length === 0)
            return;
        if (sender.running) {
            Notifs.say("send", "Still sending", "Try again in a moment", () => {}, true);
            return;
        }
        sender.what = (paths.length === 1 ? paths[0].split("/").pop() : paths.length + " files") + " to " + to.name;
        sender.command = script(["send", to.id].concat(paths));
        sender.running = true;
    }

    // Runs as long as the shell does.
    Process { running: true; command: root.script(["start"]) }
    Timer { id: soon; interval: 700; onTriggered: root.look() }
    Timer {
        interval: root.watchers > 0 ? 3000 : 60000
        running: root.watchers > 0 || root.installed || !root.known
        repeat: true
        triggeredOnStart: true
        onTriggered: root.look()
    }
    Process {
        id: reader
        command: root.script(["list"])
        stdout: StdioCollector {
            onStreamFinished: {
                let d;
                try { d = JSON.parse(text); } catch (e) { return; }
                root.installed = d.installed;
                root.on = d.on;
                root.known = true;
                // Low once, not every minute.
                for (const p of d.phones.filter(p => p.paired && p.charge >= 0)) {
                    const old = root.list.find(o => o.id === p.id);
                    if (p.charge <= 15 && !p.charging && old && old.charge > 15)
                        Notifs.say("bat", p.name + " is at " + p.charge + "%", "Time to charge your phone", () => Ui.phoneWindow = true);
                }
                root.list = d.phones;
            }
        }
    }
    Process {
        id: sender
        property string what: ""
        onExited: code => Notifs.say("send", code === 0 ? "On its way" : "Could not send it", what, () => Ui.phoneWindow = true, code === 0)
    }
}
