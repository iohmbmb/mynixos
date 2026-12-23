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

    // Clipboard history, through cliphist. Copies that a password manager marks
    // as sensitive are not stored by cliphist, and are not announced here.
    Process {
        running: true
        command: ["wl-paste", "--watch", "sh", "-c", 'cliphist store; echo "${CLIPBOARD_STATE:-data}"']
        stdout: SplitParser {
            onRead: state => {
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
