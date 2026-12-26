import QtQuick
import Qt.labs.folderlistmodel
import Quickshell
import Quickshell.Io
import "lib/logic.js" as Logic

// What the Files window shows: where you are, what is there, what is picked.
Item {
    id: root

    property string path: Config.home
    property var past: []
    property var future: []
    property string filter: ""
    property string order: "name"      // name, size or date
    property bool backwards: false
    property var everything: []        // the same without the search
    property var entries: []           // [{ name, path, folder, size, date }]
    property var picked: ({})          // path -> true
    property int anchor: 0
    property var places: []            // [{ key, path }]
    property var drives: []            // [{ device, name, size, mount }]
    property real free: 0

    readonly property string trash: (Quickshell.env("XDG_DATA_HOME") ?? (Config.home + "/.local/share")) + "/Trash/files"
    readonly property bool inTrash: path === trash
    readonly property var chosen: entries.filter(e => picked[e.path])
    readonly property string title: inTrash ? "Trash" : path === Config.home ? "Home" : path === "/" ? "Computer" : path.split("/").pop()

    property bool foldersOnly: false
    property var wish: []              // paths to pick as soon as they are there

    signal moved()
    signal granted(int index)

    function go(to, quietly) {
        if (to === path)
            return;
        if (!quietly) {
            past = past.concat([path]);
            future = [];
        }
        path = to;
        filter = "";
        picked = {};
        anchor = 0;
        FileJobs.problem = "";
        moved();
        room.running = true;
    }
    function back() {
        if (past.length === 0)
            return;
        const to = past[past.length - 1];
        future = future.concat([path]);
        past = past.slice(0, -1);
        go(to, true);
    }
    function forward() {
        if (future.length === 0)
            return;
        const to = future[future.length - 1];
        past = past.concat([path]);
        future = future.slice(0, -1);
        go(to, true);
    }
    function up() {
        if (path !== "/" && !inTrash)
            go(path.slice(0, path.lastIndexOf("/")) || "/");
    }
    // A typed address is checked first.
    function goTyped(text) {
        checker.command = ["bash", Quickshell.shellPath("scripts/files.sh"), "check", text.trim().replace(/^~/, Config.home)];
        checker.running = true;
    }

    function pick(index, how) {
        const e = entries[index];
        if (!e)
            return;
        if (how === "add") {
            const copy = Object.assign({}, picked);
            if (copy[e.path])
                delete copy[e.path];
            else
                copy[e.path] = true;
            picked = copy;
            anchor = index;
        } else if (how === "range") {
            const some = {};
            for (let i = Math.min(anchor, index); i <= Math.max(anchor, index); i++)
                some[entries[i].path] = true;
            picked = some;
        } else {
            picked = { [e.path]: true };
            anchor = index;
        }
    }
    function pickAll() {
        const all = {};
        for (const e of entries)
            all[e.path] = true;
        picked = all;
    }
    function open(e) {
        if (e.folder && !inTrash)
            go(e.path);
        else if (!inTrash)
            Quickshell.execDetached({ command: ["xdg-open", e.path], workingDirectory: path });
    }
    function openChosen() {
        const some = chosen;
        if (some.length === 1)
            open(some[0]);
        else
            some.filter(e => !e.folder).slice(0, 10).forEach(e => open(e));
    }
    function terminal(folder) { Quickshell.execDetached({ command: [Config.terminal], workingDirectory: folder }); }
    function hold(move) {
        if (chosen.length > 0 && !(inTrash && !move))
            FileJobs.held = { move: move, paths: chosen.map(e => e.path) };
    }
    function paste() { if (!inTrash) FileJobs.paste(path); }
    function discard() {
        if (chosen.length > 0 && !inTrash)
            FileJobs.add("Moving to the Trash", ["trash"].concat(chosen.map(e => e.path)));
    }
    // Without the Trash. The window asks first, and only these are deleted, even
    // if something else has been picked in the meantime.
    // (Not called destroy: every QML object already has one, which ends the object.)
    function deleteForever(paths) {
        if (paths.length > 0 && !inTrash)
            FileJobs.add("Deleting for good", ["destroy"].concat(paths));
    }
    // Between folders here, files move, or copy if you hold Ctrl first. From another
    // app they are always copied, so nothing disappears from where it was.
    function receive(drop, folder) {
        const paths = Logic.paths(drop.urls);
        drop.accept(Qt.CopyAction);
        if (paths.length === 0) {
            FileJobs.problem = "Only files can be dropped here";
            return;
        }
        const how = drop.formats.includes("application/x-halfmoon-files") ? drop.getDataAsString("application/x-halfmoon-files") : "";
        const own = how !== "";
        const move = how === "move";
        if (folder === trash) {
            if (own)
                FileJobs.add("Moving to the Trash", ["trash"].concat(paths));
            return;
        }
        // Letting go where it already was does nothing.
        const real = move ? paths.filter(p => p !== folder && (p.slice(0, p.lastIndexOf("/")) || "/") !== folder) : paths;
        if (real.length > 0)
            FileJobs.add(move ? "Moving" : "Copying", [move ? "move" : "copy", folder].concat(real));
    }
    function restore() { FileJobs.add("Restoring", ["restore"].concat(chosen.map(e => e.name))); }
    function erase() { FileJobs.add("Deleting", ["erase"].concat(chosen.map(e => e.name))); }
    function openDrive(drive) {
        if (drive.mount) {
            go(drive.mount);
            return;
        }
        mounter.command = ["udisksctl", "mount", "--no-user-interaction", "-b", drive.device];
        mounter.running = true;
    }
    function eject(drive) {
        if (path === drive.mount || path.startsWith(drive.mount + "/"))
            go(Config.home);
        mounter.command = ["udisksctl", "unmount", "--no-user-interaction", "-b", drive.device];
        mounter.running = true;
    }

    function rebuild() {
        const all = [], every = [];
        const wanted = filter.toLowerCase();
        for (let i = 0; i < source.count; i++) {
            const name = source.get(i, "fileName");
            every.push({ name: name, folder: source.get(i, "fileIsDir") });
            if (wanted !== "" && !name.toLowerCase().includes(wanted))
                continue;
            const folder = source.get(i, "fileIsDir");
            if (foldersOnly && !folder)
                continue;
            all.push({ name: name, path: (path === "/" ? "" : path) + "/" + name, folder: folder,
                size: folder ? 0 : source.get(i, "fileSize"), date: source.get(i, "fileModified") });
        }
        const sign = backwards ? -1 : 1;
        all.sort((a, b) => (b.folder - a.folder) || sign * (order === "size" ? b.size - a.size : order === "date" ? b.date - a.date : 0)
            || (order === "name" ? sign : 1) * Logic.natural(a.name, b.name));
        everything = every;
        entries = all;
        const still = {};
        for (const e of all)
            if (picked[e.path])
                still[e.path] = true;
        picked = still;
        const first = all.findIndex(e => wish.includes(e.path));
        if (first >= 0) {
            const some = {};
            for (const e of all)
                if (wish.includes(e.path))
                    some[e.path] = true;
            picked = some;
            anchor = first;
            wish = [];
            granted(first);
        }
    }
    onFilterChanged: soon.restart()
    onOrderChanged: soon.restart()
    onBackwardsChanged: soon.restart()

    // Reads the folder and notices when something in it changes.
    FolderListModel {
        id: source
        folder: Logic.address(root.path)
        showDirs: true
        showHidden: Settings.filesHidden || root.inTrash
        showOnlyReadable: false
        sortField: FolderListModel.Unsorted
        onStatusChanged: soon.restart()
        onCountChanged: soon.restart()
    }
    Connections {
        target: source
        function onDataChanged() { soon.restart(); }
        function onRowsInserted() { soon.restart(); }
        function onRowsRemoved() { soon.restart(); }
        function onModelReset() { soon.restart(); }
    }
    Timer {
        id: soon
        interval: 30
        onTriggered: root.rebuild()
    }
    Connections {
        target: FileJobs
        function onFinished() {
            soon.restart();
            room.running = true;
        }
    }

    Process {
        id: checker
        stdout: StdioCollector { onStreamFinished: if (text.trim() !== "") root.go(text.replace(/\n$/, "")) }
        stderr: StdioCollector { onStreamFinished: if (text.trim() !== "") FileJobs.problem = text.trim() }
    }
    Process {
        running: true
        command: ["bash", Quickshell.shellPath("scripts/files.sh"), "places"]
        stdout: StdioCollector {
            onStreamFinished: root.places = text.split("\n").filter(l => l !== "").map(l => ({ key: l.split("\t")[0], path: l.split("\t")[1] }))
        }
    }
    Process {
        id: room
        running: true
        command: ["bash", Quickshell.shellPath("scripts/files.sh"), "free", root.path]
        stdout: StdioCollector { onStreamFinished: root.free = Number(text) || 0 }
    }
    Process {
        id: mounter
        stdout: StdioCollector {
            onStreamFinished: {
                const at = text.match(/ at (\/.*?)\.?\n?$/);
                if (at)
                    root.go(at[1]);
            }
        }
        stderr: StdioCollector { onStreamFinished: if (text.trim() !== "") FileJobs.problem = "The drive could not be opened or is still in use" }
        onExited: disks.running = true
    }
    Process {
        id: disks
        running: true
        command: ["lsblk", "-Jpo", "PATH,LABEL,FSTYPE,SIZE,MOUNTPOINT,HOTPLUG,TYPE"]
        stdout: StdioCollector {
            onStreamFinished: {
                const found = [];
                const walk = list => {
                    for (const d of list ?? []) {
                        if (d.hotplug && d.fstype && d.type !== "disk" || d.hotplug && d.fstype && !d.children)
                            found.push({ device: d.path, name: d.label || "USB drive", size: d.size, mount: d.mountpoint ?? "" });
                        walk(d.children);
                    }
                };
                try { walk(JSON.parse(text).blockdevices); } catch (e) {}
                root.drives = found;
            }
        }
    }
    Timer {
        interval: 5000
        running: true
        repeat: true
        onTriggered: disks.running = true
    }
}
