pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Laptop panels go through brightnessctl, desktop monitors through ddcutil.
Singleton {
    id: root

    property var screens: []   // { kind, id, name, level, max }
    readonly property bool available: screens.length > 0
    readonly property real level: screens[0]?.level ?? 0
    readonly property string script: Quickshell.shellPath("scripts/brightness.sh")
    property var waiting: ({})

    function set(index, v) {
        if (!screens[index])
            return;
        const copy = screens.slice();
        copy[index] = Object.assign({}, copy[index], { level: Math.max(0.01, Math.min(1, v)) });
        screens = copy;
        // Monitors answer slowly, so only the newest value of each is sent.
        waiting[index] = true;
        if (!send.running)
            send.start();
    }

    Timer {
        id: send
        interval: 80
        onTriggered: {
            const next = Object.keys(root.waiting)[0];
            if (next === undefined)
                return;
            if (!writer.running) {
                delete root.waiting[next];
                const s = root.screens[next];
                writer.command = ["sh", root.script, "set", s.kind, s.id, String(Math.round(s.level * s.max))];
                writer.running = true;
            }
            if (Object.keys(root.waiting).length > 0)
                restart();
        }
    }
    Process { id: writer }
    Process {
        running: true
        command: ["sh", root.script, "list"]
        stdout: StdioCollector {
            onStreamFinished: root.screens = text.trim().split("\n").map(l => l.split("|")).filter(f => f.length === 5)
                .map(f => ({ kind: f[0], id: f[1], name: f[2], level: Number(f[3]) / Number(f[4]), max: Number(f[4]) }))
        }
    }
}
