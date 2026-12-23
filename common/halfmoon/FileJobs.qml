pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Copies, moves and deletions, one after the other. They carry on when the
// Files window closes.
Singleton {
    id: root

    property var waiting: []        // [{ what, args }]
    property string what: ""
    property string problem: ""
    property var held: null         // { move, paths } after Copy or Cut
    readonly property bool busy: worker.running
    signal finished()

    function add(what, args) {
        waiting = waiting.concat([{ what: what, args: args }]);
        next();
    }
    function next() {
        if (worker.running || waiting.length === 0)
            return;
        const job = waiting[0];
        waiting = waiting.slice(1);
        what = job.what;
        problem = "";
        worker.command = ["bash", Quickshell.shellPath("scripts/files.sh")].concat(job.args);
        worker.running = true;
    }
    function paste(folder) {
        if (!held)
            return;
        add(held.move ? "Moving" : "Copying", [held.move ? "move" : "copy", folder].concat(held.paths));
        if (held.move)
            held = null;
    }

    Process {
        id: worker
        stderr: StdioCollector {
            onStreamFinished: if (text.trim() !== "") root.problem = text.trim().split("\n").pop()
        }
        onExited: {
            root.finished();
            Qt.callLater(root.next);
        }
    }
}
