pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "lib/logic.js" as Logic

// Looks for packages and options in the NixOS version this computer runs.
Singleton {
    id: root
    property bool first: false         // the list of packages is being made
    function look(search, kind, done) {
        const words = String(search ?? "").toLowerCase().replace(/[^a-z0-9.+_-]+/g, " ").trim().split(" ").filter(w => w !== "").slice(0, 4);
        if (words.length === 0)
            return "Error: there is nothing to search for";
        if (finder.running)
            return "Error: another search is still running";
        finder.done = done;
        finder.words = words.join(" ");
        finder.command = ["bash", Quickshell.shellPath("scripts/nixos.sh"), ["package", "option"].includes(kind) ? kind : "both"].concat(words);
        finder.running = true;
        slow.restart();
    }
    Timer {
        id: slow
        interval: 6000
        onTriggered: if (finder.running) Notifs.say("flake", "Reading the list of packages", "The first time after an update takes a minute or more", () => {}, true)
    }
    Process {
        id: finder
        property var done: null
        property string words: ""
        stdout: StdioCollector {
            onStreamFinished: {
                const then = finder.done;
                finder.done = null;
                if (then)
                    then(Logic.nixAnswer(text, finder.words));
            }
        }
    }
}
