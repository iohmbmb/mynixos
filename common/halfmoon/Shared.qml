pragma Singleton
import QtQuick
import Qt.labs.folderlistmodel
import Quickshell
import Quickshell.Io
import "lib/logic.js" as Logic

// Your own events and connected calendars, shared between your computers.
// Each computer writes only its own file, and reads them all. So two computers
// can never overwrite each other, whatever carries the folder around: Syncthing
// (see halfmoon.sync in halfmoon.nix), Nextcloud, or nothing at all.
Singleton {
    id: root

    readonly property string folder: Config.sharedFolder !== "" ? Config.sharedFolder.replace(/^~/, Config.home) : Config.home + "/.local/share/halfmoon/shared"
    property bool ready: false
    property bool mineRead: false
    property var files: ({})           // file name -> items
    property string problem: ""
    readonly property string mine: Settings.device + ".json"
    readonly property var items: Logic.together(files)
    readonly property var others: Object.keys(files).filter(f => f !== mine && /^[0-9a-f]+\.json$/.test(f))

    function of(kind) { return Object.values(items).filter(x => x.kind === kind && !x.gone); }
    function fresh() { return Date.now().toString(36) + Math.floor(Math.random() * 1e12).toString(36); }

    // Adds or changes something. Without an id it is new.
    function put(item) {
        const old = items[item.id ?? ""] ?? { stamp: 0 };
        const x = Object.assign({ id: fresh() }, item, { stamp: Math.max(Date.now(), old.stamp + 1) });
        set((files[mine] ?? []).filter(y => y.id !== x.id).concat([x]));
    }
    // A removed one leaves a note behind, or it would come back from the others.
    function drop(id) {
        if (items[id])
            set((files[mine] ?? []).filter(y => y.id !== id).concat([{ id: id, gone: true, stamp: Math.max(Date.now(), items[id].stamp + 1) }]));
    }
    function set(list) {
        const old = Date.now() - 400 * 86400000;
        files = Object.assign({}, files, { [mine]: list.filter(x => !x.gone || x.stamp > old) });
        save.restart();
    }
    Timer {
        id: save
        interval: 200
        // Never before the old file has been read, or it would be lost.
        onTriggered: if (root.ready && root.mineRead) own.setText(JSON.stringify({ computer: host.name, items: root.files[root.mine] ?? [] }, null, 1))
    }

    Component.onCompleted: if (Settings.device === "") Settings.device = newName()
    function newName() {
        let name = "";
        for (let i = 0; i < 12; i++)
            name += Math.floor(Math.random() * 16).toString(16);
        return name;
    }
    Process {
        id: host
        property string name: ""
        running: true
        command: ["sh", "-c", 'mkdir -p -- "$1" && chmod 700 -- "$1"; cat /proc/sys/kernel/hostname', "_", root.folder]
        stdout: StdioCollector {
            onStreamFinished: {
                host.name = text.trim();
                root.ready = true;
            }
        }
    }

    FileView {
        id: own
        path: root.ready && Settings.device !== "" ? root.folder + "/" + root.mine : ""
        printErrors: false
        onLoaded: {
            if (root.mineRead)
                return;
            let kept = [];
            try {
                kept = Logic.readShared(text());
            } catch (e) {
                // Damaged. It is left alone, and a new file starts beside it.
                Settings.device = root.newName();
                return;
            }
            root.begin(kept);
        }
        onLoadFailed: error => {
            if (root.mineRead)
                return;
            if (error === FileViewError.FileNotFound)
                root.begin([]);
            else
                root.problem = "Your events could not be read, so nothing is saved";
        }
        onSaved: {
            root.problem = "";
            // Events from before this file existed move over once.
            if (Settings.events.length > 0 || Settings.feeds.length > 0) {
                Settings.events = [];
                Settings.feeds = [];
            }
        }
        onSaveFailed: root.problem = "Your events could not be saved"
    }
    function begin(kept) {
        // Whatever was added in the first instant stays too.
        const early = files[mine] ?? [];
        const list = kept.filter(x => !early.some(y => y.id === x.id)).concat(early);
        const now = Date.now();
        // Made from the content, so moving twice cannot make doubles.
        const moved = Settings.events.map((e, i) => ({ id: "old-" + Settings.device + "-" + i + "-" + e.day, kind: "event", day: e.day, title: e.title, minutes: e.minutes ?? -1, stamp: now }))
            .concat(Settings.feeds.map((f, i) => ({ id: "oldfeed-" + Settings.device + "-" + i, kind: "feed", name: f.name, url: f.url, stamp: now })))
            .filter(x => !list.some(y => y.id === x.id));
        mineRead = true;
        files = Object.assign({}, files, { [mine]: list.concat(moved) });
        // Always, even when empty: the file also tells the others this one exists.
        save.restart();
    }

    FolderListModel {
        id: folderList
        folder: root.ready ? "file://" + root.folder.split("/").map(encodeURIComponent).join("/") : ""
        nameFilters: ["*.json"]
        showDirs: false
        onCountChanged: root.look()
        onStatusChanged: if (status === FolderListModel.Ready) root.look()
    }
    property var names: []
    function look() {
        if (!ready)
            return;
        const found = [];
        for (let i = 0; i < folderList.count; i++)
            found.push(folderList.get(i, "fileName"));
        const now = found.filter(f => f !== mine).sort();
        if (now.join() !== names.join())
            names = now;
        if (Object.keys(files).some(f => f !== mine && !now.includes(f))) {
            const left = {};
            for (const f in files)
                if (f === mine || now.includes(f))
                    left[f] = files[f];
            files = left;
        }
    }
    Variants {
        model: root.names
        FileView {
            required property string modelData
            path: root.folder + "/" + modelData
            watchChanges: true
            printErrors: false
            onFileChanged: reload()
            onLoaded: {
                try {
                    root.files = Object.assign({}, root.files, { [modelData]: Logic.readShared(text()) });
                } catch (e) {
                    // Half written or damaged: what was read before stays.
                }
            }
        }
    }

    // Syncthing: whichever one runs on this computer. You choose who shares the
    // calendar, and only that folder is ever touched.
    property var sync: null            // see syncState in lib/logic.js
    readonly property string code: sync ? sync.code : ""
    property bool working: false
    property string trouble: ""
    property bool healed: false
    function ask() { if (!asker.running) asker.running = true; }
    function share(id, name) { choose(Settings.syncWith.filter(d => d.id !== id).concat([{ id: id, name: name }])); }
    function leave(id) { choose(Settings.syncWith.filter(d => d.id !== id), id); }
    function choose(list, leaving) {
        // Those who already shared it, from the NixOS file for example, stay.
        const now = Settings.syncWith.map(d => d.id);
        const extra = sync.known.filter(d => d.shares && d.id !== leaving && !now.includes(d.id) && !list.some(x => x.id === d.id)).map(d => ({ id: d.id, name: d.name }));
        Settings.syncWith = list.concat(extra);
        apply();
    }
    function apply() {
        if (working || !sync || !sync.ready)
            return;
        working = true;
        trouble = "";
        setter.command = ["sh", Quickshell.shellPath("scripts/sync.sh"), "set"].concat(Logic.syncPlan(sync, Settings.syncWith, folder));
        setter.running = true;
    }
    Process {
        id: asker
        command: ["sh", Quickshell.shellPath("scripts/sync.sh"), "look"]
        stdout: StdioCollector {
            onStreamFinished: {
                root.sync = Logic.syncState(text, root.folder);
                // A rebuild can clear what is not in the NixOS file. Your choice is put back.
                if (root.sync.ready && !root.healed && Settings.syncWith.some(d => !root.sync.known.some(k => k.id === d.id && k.shares))) {
                    root.healed = true;
                    root.apply();
                }
            }
        }
    }
    Process {
        id: setter
        stdout: StdioCollector {
            onStreamFinished: {
                root.working = false;
                root.trouble = text.trim() === "ok" ? "" : "Syncthing did not accept it";
                root.ask();
            }
        }
    }
    Timer {
        interval: 60000
        running: Settings.syncWith.length > 0
        repeat: true
        onTriggered: {
            interval = 900000;       // soon after the start, then every 15 minutes
            root.healed = false;
            root.ask();
        }
    }
}
