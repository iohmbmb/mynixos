pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "lib/logic.js" as Logic

// Printers and what is waiting to be printed. CUPS finds network printers by
// itself. This only shows them and passes your files on.
Singleton {
    id: root

    property bool known: false          // asked at least once
    property bool on: false             // CUPS is there
    property var list: []               // [{ name, nice, added, address, state, usual }]
    property var jobs: []               // [{ id, who, size }]
    property var files: []              // chosen to print, kept while the window is open
    property string problem: ""
    property string doing: ""
    property var sent: []               // ours, to tell you when they are done
    property int watchers: 0            // windows that want fresh news

    function look() { if (!reader.running) reader.running = true; }
    function add(paths) { files = files.concat(paths.filter((p, i) => !files.includes(p) && paths.indexOf(p) === i)).slice(0, 20); }

    // done(ok) once it has worked or not.
    function run(what, args, done) {
        if (worker.running)
            return;
        problem = "";
        doing = what;
        worker.done = done ?? (() => {});
        worker.command = ["bash", Quickshell.shellPath("scripts/print.sh")].concat(args);
        worker.running = true;
    }
    function send(printer, options) {
        run("Sending to the printer...", ["print", printer, String(options.copies), options.sides, options.ink, options.pages.trim().replace(/\s+/g, "")].concat(files), (ok, text) => {
            if (!ok)
                return;
            sent = sent.concat(text.split(" ").filter(j => j !== ""));
            files = [];
            Notifs.say("print", "Sent to " + Logic.printerName(printer), "You are told when it is done", null, true);
        });
    }
    function test(printer) { run("Sending a test page...", ["test", printer], (ok, text) => { if (ok) sent = sent.concat([text]); }); }

    Process {
        id: worker
        property var done: null
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = text.trim().split("\n");
                const ok = lines[0] === "ok";
                root.doing = "";
                root.problem = ok ? "" : lines[1] || "It did not work";
                const then = worker.done;
                worker.done = null;
                if (then)
                    then(ok, lines[1] ?? "");
                root.look();
            }
        }
    }
    Process {
        id: reader
        command: ["bash", Quickshell.shellPath("scripts/print.sh"), "list"]
        stdout: StdioCollector {
            onStreamFinished: {
                const now = Logic.printers(text);
                root.known = true;
                root.on = now.on;
                root.list = now.list;
                root.jobs = now.jobs;
                if (!now.on)
                    return;
                const left = root.sent.filter(id => now.jobs.some(j => j.id === id));
                if (left.length < root.sent.length) {
                    if (left.length === 0)
                        Notifs.say("print", "Printing is done", "", () => Ui.printWindow = true);
                    root.sent = left;
                }
            }
        }
    }
    Timer {
        interval: 5000
        running: root.watchers > 0 || root.sent.length > 0
        repeat: true
        triggeredOnStart: true
        onTriggered: root.look()
    }
}
