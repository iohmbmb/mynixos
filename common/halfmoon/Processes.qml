import QtQuick
import Quickshell
import Quickshell.Io
import "lib/logic.js" as Logic

// The process list of the Monitor window: reads it, sorts it, searches it and
// ends things. Processes of the same program are shown as one.
Item {
    id: root

    property string search: ""
    property string sort: "cpu"
    property string open: ""           // the program whose processes are shown
    property string asking: ""         // waiting for a second click
    property var stuck: ({})           // did not end when asked nicely
    property string busy: ""
    property string note: ""
    property bool bad: false

    property var known: ({})           // pid -> { start, ticks }
    property var about: ({})           // pid -> { command, user }
    property real time: 0
    property int cores: 1
    property var groups: ({})
    property var order: []
    readonly property var rows: Logic.processRows(groups, order, search, open)

    function read(text) {
        const now = Date.now();
        const list = Logic.processes(text);
        const seconds = (now - time) / 1000;
        const next = {};
        let fresh = false;
        for (const p of list) {
            const was = known[p.pid];
            p.cpu = was && was.start === p.start && time > 0 ? Math.max(0, (p.ticks - was.ticks) / seconds / cores) : 0;
            next[p.pid] = { start: p.start, ticks: p.ticks };
            fresh = fresh || !was || was.start !== p.start;
        }
        known = next;
        time = now;
        groups = Logic.processGroups(list, about);
        // The order rests while you are about to click, or the row would move away.
        const kept = asking !== "" || hold;
        const names = Object.keys(groups);
        order = kept ? order.filter(n => groups[n]).concat(names.filter(n => !order.includes(n)))
            : names.sort((a, b) => groups[b][sort] - groups[a][sort] || (a < b ? -1 : 1));
        if (fresh && !namer.running)
            namer.running = true;
        if (watch && now > watch.at) {
            const g = groups[watch.name];
            if (g && g.procs.some(p => !watch.pids.includes(p.pid)))
                say(watch.name + " started again by itself. Something, probably a system service, keeps it running.", true);
            watch = null;
        }
    }
    property bool hold: false          // the pointer rests on the list
    onSortChanged: order = Object.keys(groups).sort((a, b) => groups[b][sort] - groups[a][sort])

    function say(text, wrong) {
        note = text;
        bad = !!wrong;
        quiet.restart();
    }
    Timer { id: quiet; interval: 9000; onTriggered: root.note = "" }

    property var watch: null           // { name, pids, at }: does it come back?
    function end(row) {
        if (busy !== "")
            return;
        if (asking !== row.id) {
            asking = row.id;
            patience.restart();
            if (/^(quickshell|qs|hyprland|greetd|systemd|start-hyprland)$/i.test(row.name))
                say("Ending " + row.name + " can end your whole session. Save your work first.", true);
            return;
        }
        asking = "";
        busy = row.id;
        worker.row = row;
        worker.hard = !!stuck[row.id];
        worker.command = ["bash", Quickshell.shellPath("scripts/stop.sh"), worker.hard ? "hard" : "soft"].concat(row.procs.map(p => p.pid + ":" + p.start));
        worker.running = true;
    }
    Timer { id: patience; interval: 4000; onTriggered: root.asking = "" }
    Process {
        id: worker
        property var row: null
        property bool hard: false
        stdout: StdioCollector {
            onStreamFinished: {
                const row = worker.row;
                if (!row)
                    return;
                const said = text.trim().split(" ");
                root.busy = "";
                const now = Object.assign({}, root.stuck);
                delete now[row.id];
                if (said[0] === "done") {
                    root.say(row.name + " has ended.");
                    root.watch = { name: row.group, pids: row.procs.map(p => p.pid), at: Date.now() + 3000 };
                } else if (said[0] === "left") {
                    now[row.id] = true;
                    root.say(worker.hard ? row.name + " cannot be ended. It waits for a disk or a driver, and a restart clears it." : row.name + " did not close when asked. Force ends it at once, without saving.", true);
                } else {
                    root.say(row.name + " belongs to " + (row.user || "the system") + ", and was left running.", true);
                }
                root.stuck = now;
                reader.running = true;
            }
        }
    }

    Process {
        running: true
        command: ["nproc"]
        stdout: StdioCollector { onStreamFinished: root.cores = Math.max(1, Number(text.trim())) }
    }
    Process {
        id: reader
        running: true
        command: ["sh", "-c", "cat /proc/[0-9]*/stat 2>/dev/null; true"]
        stdout: StdioCollector { onStreamFinished: root.read(text) }
    }
    // Who runs it, and with which command. Only read when something new started.
    Process {
        id: namer
        command: ["sh", "-c", "stat -c 'U %U %n' /proc/[0-9]* 2>/dev/null; grep -sazH '' /proc/[0-9]*/cmdline | tr '\\0' '\\n'; true"]
        stdout: StdioCollector { onStreamFinished: root.about = Logic.processAbout(text) }
    }
    Timer {
        interval: 2000
        running: true
        repeat: true
        onTriggered: reader.running = true
    }
}
