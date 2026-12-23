pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "lib/logic.js" as Logic

// The assistant's only way to write a file. The folders are chosen by you, in
// the panel. Nothing here can be reached by the assistant except "plan", which
// changes nothing, and "write", which runs only after your yes.
Singleton {
    id: root

    readonly property var allowed: Settings.writeIn
    readonly property var keptOut: Settings.writeNever
    property string problem: ""

    function nice(path) { return Logic.shortPath(path, Config.home); }

    // What it would do, for the card you say yes to, or { error }.
    function plan(a) {
        const how = a.how ?? "new";
        if (!["new", "add", "replace"].includes(how))
            return { error: "how must be new, add or replace" };
        const spot = Logic.place(a.path, Config.home, allowed, keptOut);
        if (spot.error)
            return spot;
        const size = Logic.textSize(a.content);
        if (size === 0)
            return { error: "content must be plain text, up to 100 KB, and not empty" };
        return { how: how, root: spot.root, rest: spot.rest, path: spot.path, size: size, text: a.content };
    }
    function write(a, done) {
        // Checked again: you may have changed the folders since the card came up.
        const p = plan(a);
        if (p.error)
            return "Error: " + p.error;
        if (pen.running)
            return "Error: another file is still being written";
        pen.plan = p;
        pen.done = done;
        pen.command = ["bash", Quickshell.shellPath("scripts/write.sh"), "write", p.root, p.rest, p.how, String(p.size)].concat(keptOut);
        pen.running = true;
        return null;
    }
    Process {
        id: pen
        property var plan: null
        property var done: null
        stdinEnabled: true
        // The script knows the length, so a cut-off text is never saved.
        onStarted: pen.write(pen.plan.text)
        stdout: StdioCollector {
            onStreamFinished: {
                const done = pen.done;
                pen.done = null;
                if (!done)
                    return;
                const lines = text.split("\n");
                if (lines[0] !== "ok")
                    done("Error: " + (lines[1] || "nothing was written"));
                else
                    done("Saved as " + root.nice(pen.plan.path) + (lines[1] ? ". The old version is kept as " + lines[1] : ""));
            }
        }
    }

    // Your choices. Each folder is checked before it goes on a list.
    function choose(folder, never) {
        if (looker.running)
            return;
        problem = "";
        looker.never = never;
        looker.command = ["bash", Quickshell.shellPath("scripts/write.sh"), "check", folder];
        looker.running = true;
    }
    function forget(folder) {
        Settings.writeIn = allowed.filter(f => f !== folder);
        Settings.writeNever = keptOut.filter(f => f !== folder);
    }
    signal chosen()
    Process {
        id: looker
        property bool never: false
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = text.split("\n");
                if (lines[0] !== "ok") {
                    root.problem = lines[1] || "This folder could not be checked";
                    return;
                }
                root.forget(lines[1]);
                if (looker.never)
                    Settings.writeNever = root.keptOut.concat([lines[1]]);
                else
                    Settings.writeIn = root.allowed.concat([lines[1]]);
                root.chosen();
            }
        }
    }
    function covered(folder) { return keptOut.some(f => (folder + "/").startsWith(f + "/")); }

    // What the assistant is told.
    readonly property string rules: allowed.length === 0
        ? " You may not write files anywhere yet: the user chooses the folders under Skills, Write files, in this panel. You cannot change that."
        : " You may write text files only in these folders and the ones inside them: " + allowed.map(nice).join(", ") + "."
            + (keptOut.length > 0 ? " Never in: " + keptOut.map(nice).join(", ") + "." : "")
            + " Everything else is refused, and only the user can change these folders. You cannot read, move or delete files."
}
