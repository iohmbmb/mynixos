pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland

// The switches in the control centre, and clipboard history.
Singleton {
    id: root

    property bool awake: false
    readonly property bool recording: recorder.running
    property var copies: []       // { id line, text }

    Process {
        running: root.awake
        command: ["systemd-inhibit", "--what=idle", "--who=halfmoon", "--why=Stay awake", "sleep", "infinity"]
    }

    // Night light. The slider goes from 6000 K down to 2500 K.
    readonly property int kelvin: Math.round(6000 - 3500 * Settings.warmth)
    // hyprsunset takes its warmth at start, so a change restarts it.
    property bool rewarm: false
    onKelvinChanged: if (Settings.nightLight) warm.restart()
    Timer {
        id: warm
        interval: 300
        onTriggered: if (sunset.running) root.rewarm = true
    }
    Process {
        id: sunset
        running: Settings.nightLight && !root.rewarm
        command: ["hyprsunset", "-t", String(root.kelvin)]
        onExited: root.rewarm = false
    }

    function toggleRecording() {
        if (recorder.running) {
            recorder.signal(2); // finishes the file properly
            return;
        }
        const stamp = Qt.formatDateTime(new Date(), "yyyy-MM-dd_HH-mm-ss");
        recorder.command = ["sh", "-c", 'mkdir -p "$HOME/Videos" && exec wf-recorder -o "$1" -f "$HOME/Videos/$2.mp4"', "_", Ui.focusedScreen(), stamp];
        recorder.running = true;
    }
    Process { id: recorder }

    // Clipboard history, through cliphist. scripts/clip.sh leaves passwords out.
    // Another list of private apps only counts for a new watcher.
    readonly property string secret: Config.privateApps.join("\n")
    onSecretChanged: {
        if (!watcher.running)
            return;
        watcher.running = false;
        renew.restart();
    }
    Timer {
        id: renew
        interval: 400
        onTriggered: {
            starting.restart();
            watcher.running = true;
        }
    }
    Process {
        id: watcher
        running: true
        command: ["wl-paste", "--watch", "sh", Quickshell.shellPath("scripts/clip.sh")].concat(Config.privateApps.map(a => a.toLowerCase()))
        stdout: SplitParser {
            onRead: state => {
                if (state.trim() === "private" && !starting.running)
                    Notifs.say("key", "Copied, kept private", "Not saved in the clipboard history", () => {}, true);
                if (state.trim() !== "data")
                    return;
                // The first one is only what was already there when the shell started.
                lister.announce = !starting.running;
                root.loadCopies();
            }
        }
    }
    Timer {
        id: starting
        interval: 2000
        running: true
    }
    function loadCopies() { lister.running = true; }
    function clearCopies() {
        Quickshell.execDetached(["cliphist", "wipe"]);
        copies = [];
    }
    function tidy(text) {
        const image = text.match(/^\[\[ binary data .* (\w+) (\d+x\d+) \]\]$/);
        return image ? "Image, " + image[2].replace("x", " by ") : text.replace(/\s+/g, " ").trim();
    }
    function copyAgain(line) {
        Quickshell.execDetached(["sh", "-c", 'printf "%s" "$1" | cliphist decode | wl-copy', "_", line]);
    }
    function copy(text) { Quickshell.execDetached(["wl-copy", "--", text]); }
    Process {
        id: lister
        property bool announce: false
        command: ["cliphist", "list"]
        stdout: StdioCollector {
            onStreamFinished: {
                root.copies = text.split("\n").filter(l => l !== "").slice(0, 200)
                    .map(l => ({ line: l, text: root.tidy(l.slice(l.indexOf("\t") + 1)) }));
                if (lister.announce && root.copies.length > 0)
                    Notifs.say("clip", "Copied", root.copies[0].text, () => Ui.openClipboard(Ui.focusedScreen()), true);
                lister.announce = false;
            }
        }
    }

    // The whole of something copied, not only its first line. Pictures come as base64.
    function readCopy(line, image, done) {
        reader.done = done;
        reader.command = ["sh", "-c", 'printf "%s" "$1" | cliphist decode' + (image ? " | base64 -w 0" : ""), "_", line];
        reader.running = true;
    }
    Process {
        id: reader
        property var done: null
        stdout: StdioCollector { onStreamFinished: if (text !== "" && reader.done) reader.done(text) }
    }
    // Lets you select a part of the screen. Nothing happens if you press Escape.
    function look(done) {
        Ui.letGo();
        looker.done = done;
        looker.running = true;
    }
    Process {
        id: looker
        property var done: null
        // The picture stays in memory-backed storage and is replaced by the next one.
        command: ["sh", "-c", 'sleep 0.2; area=$(slurp) || exit 1; umask 077; file="$1/halfmoon-look-$(date +%s%N).png"; grim -g "$area" "$file" && echo "$file" && base64 -w 0 "$file"', "_", root.runtime]
        stdout: StdioCollector {
            onStreamFinished: {
                const cut = text.indexOf("\n");
                if (cut > 0 && looker.done) {
                    root.forgetLook();
                    looker.done(text.slice(cut + 1).trim(), text.slice(0, cut));
                }
            }
        }
    }
    property string looked: ""
    function forgetLook() {
        if (looked !== "")
            Quickshell.execDetached(["rm", "-f", "--", looked]);
        looked = "";
    }

    // Reads a dropped file: done(kind, content), where kind is text, cut, image or error.
    property var toRead: []
    function readFile(path, done) {
        toRead = toRead.concat([{ path: path, done: done }]);
        readNext();
    }
    function readNext() {
        if (opener.running || toRead.length === 0)
            return;
        opener.job = toRead[0];
        toRead = toRead.slice(1);
        opener.command = ["bash", Quickshell.shellPath("scripts/attach.sh"), opener.job.path];
        opener.running = true;
    }
    Process {
        id: opener
        property var job: null
        stdout: StdioCollector {
            onStreamFinished: {
                const cut = text.indexOf("\n");
                if (opener.job && cut > 0)
                    opener.job.done(text.slice(0, cut), text.slice(cut + 1).replace(/\n$/, ""));
            }
        }
        onExited: Qt.callLater(root.readNext)
    }

    function launch(entry) {
        if (entry.runInTerminal)
            Quickshell.execDetached({ command: [Config.terminal, "-e"].concat(entry.command), workingDirectory: entry.workingDirectory });
        else
            entry.execute();
    }

    // Runs a longer job in a terminal and remembers what it said, to explain a failure.
    property bool rebuildFailed: false
    property string working: ""        // the job that is running, in words
    readonly property string runtime: Quickshell.env("XDG_RUNTIME_DIR") ?? "/tmp"
    readonly property string rebuildLog: runtime + "/halfmoon-rebuild.log"
    function rebuild() { Versions.rebuild(); }
    function inTerminal(name, command, after) {
        // One at a time: they all share the log, and Nix would wait anyway.
        if (working !== "") {
            Notifs.say("flake", working + " is still running", "Look for its terminal", () => {}, true);
            return;
        }
        rebuildFailed = false;
        working = name;
        waiting.after = after ?? null;
        waiting.left = 3600;
        // The answer of the last job must be gone before this one is waited for.
        Quickshell.execDetached(["sh", "-c", 'rm -f -- "$1.done"; shift; exec "$@"', "_", rebuildLog, Config.terminal, "-e", "bash", Quickshell.shellPath("scripts/rebuild.sh"), command, rebuildLog]);
        waiting.restart();
    }
    Timer {
        id: waiting
        property int left: 0
        property var after: null
        interval: 3000
        repeat: true
        onTriggered: {
            if (left-- <= 0) {
                stop();
                root.working = "";
            } else
                outcome.running = true;
        }
    }
    Process {
        id: outcome
        command: ["cat", root.rebuildLog + ".done"]
        stdout: StdioCollector {
            onStreamFinished: {
                if (text.trim() === "" || !waiting.running)
                    return;
                waiting.stop();
                const name = root.working;
                root.working = "";
                root.rebuildFailed = text.trim() !== "0";
                if (root.rebuildFailed)
                    Notifs.say("flake", name + " did not work", "Click to see what the error means", () => Ollama.explainRebuild());
                else
                    Notifs.say("flake", name + " is done", "", () => Ui.command = "system");
                if (waiting.after)
                    waiting.after();
            }
        }
    }
    function readRebuild(done) {
        failure.done = done;
        failure.running = true;
    }
    Process {
        id: failure
        property var done: null
        command: ["sh", "-c", 'tail -n 150 "$1" | sed "s/$(printf "\\033")\\[[0-9;]*[A-Za-z]//g" | tail -c 7000', "_", root.rebuildLog]
        stdout: StdioCollector { onStreamFinished: if (text !== "" && failure.done) failure.done(text) }
    }

    function power(action) {
        Ui.close();
        if (action === "lock")
            Ui.lockRequested();
        else if (action === "logout")
            Hypr.logOut();
        else
            Quickshell.execDetached(["systemctl", action]);
    }
}
