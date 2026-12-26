pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "lib/logic.js" as Logic

// The versions of this NixOS computer and its updates, through scripts/system.sh.
// Looking never changes anything. What does change something runs in a terminal,
// where you see it happen and type your password yourself.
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
    readonly property string busy: Tools.working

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
    function back(number) { Tools.inTerminal("Going back to version " + number, line(["back", String(number)]), look); }
    function clean(keep) { Tools.inTerminal("The clean-up", line(["clean", String(keep)]), look); }

    function remove(numbers) {
        const old = numbers.filter(n => n !== now && list.some(v => v.number === n));
        if (old.length > 0)
            Tools.inTerminal(old.length === 1 ? "Removing version " + old[0] : "Removing " + old.length + " versions", line(["remove"].concat(old.map(String))), look);
    }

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
