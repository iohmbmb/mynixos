pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "lib/logic.js" as Logic

// The versions of this NixOS computer and its updates, through scripts/system.sh.
// Looking never changes anything. Updates and rebuilds run in a terminal, where you
// can read what they say. Removing versions and going back to one is done by
// scripts/versions.sh, once you typed your password in the window of Prompt.qml.
Singleton {
    id: root

    property bool known: false
    property var facts: ({})
    readonly property var list: facts.versions ?? []
    readonly property int now: facts.now ?? 0
    readonly property string folder: facts.folder ?? ""
    readonly property bool restart: facts.restart ?? false
    readonly property var inputs: facts.inputs ?? []
    readonly property var current: list.find(v => v.number === now) ?? null
    readonly property var before: list.find(v => v.number < now) ?? null

    // Updates that were found: null before you looked.
    property var newer: null
    property string problem: ""
    property real looked: 0
    readonly property bool looking: finder.running
    readonly property string busy: Tools.working !== "" ? Tools.working : job

    // The rebuild command: yours if you wrote one, or else one that fits the folder.
    readonly property string command: Config.rebuild !== "sudo nixos-rebuild switch" || folder === "" || folder === "/etc/nixos" ? Config.rebuild
        : "sudo nixos-rebuild switch --flake " + quote(facts.submodules ? "git+file://" + encodeURI(folder) + "?submodules=1" : folder)
    readonly property string wanted: (Config.flake || (Config.rebuild.match(/--flake\s+["']?([^\s"'#?]+)/) ?? [])[1] || "").replace(/^(path:|git\+file:\/\/)/, "").replace(/^~/, Config.home)

    function quote(text) { return "'" + text.replace(/'/g, "'\\''") + "'"; }
    function script(words) { return ["bash", Quickshell.shellPath("scripts/system.sh")].concat(words); }
    function line(words) { return script(words).map(quote).join(" "); }

    function look() { reader.running = true; }
    onWantedChanged: Qt.callLater(look)
    function check() {
        problem = "";
        finder.running = true;
    }
    function update() { Tools.inTerminal("The update", line(["update", folder, command]), () => { newer = []; look(); }); }
    function rebuild() { Tools.inTerminal("The rebuild", command, look); }
    function back(number) {
        change(["back", String(number)], "Go to another version", "The computer changes to version " + number + " now, and starts with it next time.",
            "Going to version " + number, () => "Version " + number + " is in use");
    }
    function clean(keep) {
        const n = list.filter((v, i) => i >= keep && v.number !== now).length;
        change(["keep", String(keep)], "Remove old versions", "Everything but the last " + keep + " versions goes for good. The computer keeps running version " + now + ".",
            "Removing old versions", said => "Removed " + count(n) + said);
    }
    function count(n) { return n + (n === 1 ? " version" : " versions"); }

    function remove(numbers) {
        const old = numbers.filter(n => n !== now && list.some(v => v.number === n)).sort((a, b) => a - b);
        if (old.length === 0)
            return;
        const last = String(old[old.length - 1]);
        const names = old.length === 1 ? "Version " + last + " goes" : old.length > 8 ? count(old.length) + " go" : "Versions " + old.slice(0, -1).join(", ") + " and " + last + " go";
        change(["remove"].concat(old.map(String)), "Remove old versions", names + " for good. The computer keeps running version " + now + ".",
            "Removing " + count(old.length), said => "Removed " + count(old.length) + said);
    }

    // ---- With admin rights. Only the copy NixOS installed may run: it cannot be
    // changed by other programs, unlike one in a folder of yours.
    property string job: ""            // what is being done
    property string title: ""          // what Prompt.qml says it is for
    property string detail: ""
    property string done: ""           // how it went, for a while
    property string failed: ""
    function change(words, name, why, doing, after) {
        if (busy !== "")
            return;
        done = "";
        failed = "";
        title = name;
        detail = why;
        job = doing;
        worker.after = after;
        worker.words = words;
        worker.command = ["sh", "-c", 'p=$(readlink -f /etc/halfmoon/versions) && [ -x "$p" ] || exit 99; exec pkexec "$p" "$@"', "_"].concat(words);
        worker.running = true;
    }
    Process {
        id: worker
        property var after: null
        property var words: []
        stdout: StdioCollector { id: said }
        stderr: StdioCollector { id: wrong }
        onExited: code => {
            root.job = "";
            root.title = "";
            root.detail = "";
            root.look();
            if (code === 0) {
                const freed = said.text.match(/([\d.,]+) ([KMGT]iB) freed/);
                root.done = worker.after(freed ? ", " + root.size(Number(freed[1].replace(",", ".")), freed[2]) + " free again" : "");
                fade.restart();
            } else if (code === 99) {
                root.failed = "This part comes with your next rebuild. Then it works from here.";
            } else if (code === 127) {
                root.failed = "No password window answered. Rebuild and log in again, or see if another program asks for passwords.";
            } else if (code !== 126) {
                // 126 is you saying no.
                root.failed = Logic.oneLine(wrong.text.trim().split("\n").pop() || "It did not work", 200);
            }
        }
    }
    function size(n, unit) {
        const mb = n * ({ KiB: 1 / 1024, MiB: 1, GiB: 1024, TiB: 1048576 })[unit];
        return mb >= 1000 ? (mb / 1024).toFixed(1) + " GB" : Math.round(mb) + " MB";
    }
    Timer { id: fade; interval: 12000; onTriggered: root.done = "" }

    // What changed in a version: number -> list, read once.
    property var changes: ({})
    property string seen: ""
    function compare(number) {
        const older = list.find(v => v.number < number);
        if (!older || changes[number] !== undefined || differ.running)
            return;
        differ.number = number;
        differ.command = script(["diff", String(older.number), String(number)]);
        differ.running = true;
    }
    readonly property int comparing: differ.running ? differ.number : 0

    Process {
        id: reader
        command: root.script(["info", root.wanted])
        stdout: StdioCollector {
            onStreamFinished: {
                try { root.facts = JSON.parse(text); } catch (e) { return; }
                root.known = true;
                // Each one is compared with the one before it, which may be gone now.
                const numbers = root.list.map(v => v.number).join();
                if (root.seen !== "" && root.seen !== numbers)
                    root.changes = {};
                root.seen = numbers;
            }
        }
    }
    Process {
        id: finder
        command: root.script(["check", root.folder])
        stdout: StdioCollector {
            onStreamFinished: {
                let d;
                try { d = JSON.parse(text); } catch (e) { d = { error: "the search for updates failed" }; }
                root.problem = d.error ?? "";
                if (d.newer) {
                    root.newer = d.newer;
                    root.looked = Date.now();
                }
            }
        }
    }
    Process {
        id: differ
        property int number: 0
        stdout: StdioCollector { onStreamFinished: root.changes = Object.assign({}, root.changes, { [differ.number]: Logic.changes(text) }) }
    }
}
