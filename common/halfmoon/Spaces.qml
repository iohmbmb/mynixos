pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import "lib/logic.js" as Logic

// Which workspaces belong to which screen, as Hyprland has them. The bar, the
// overview, the gestures and the assistant all ask here.
Singleton {
    id: root

    readonly property var names: [Ui.mainScreen].concat(Quickshell.screens.map(s => s.name).filter(n => n !== Ui.mainScreen))
    // With one screen you get twice as many.
    readonly property int count: Math.max(1, Config.workspacesPerScreen) * (names.length < 2 ? 2 : 1)
    property var rules: ({})
    readonly property var live: {
        const out = {};
        for (const w of Hyprland.workspaces.values)
            if (w.id > 0 && w.monitor)
                out[w.id] = w.monitor.name;
        return out;
    }
    readonly property var all: Logic.spaces(names, count, rules, live)
    function of(screen) { return all[screen] ?? all[names[0]] ?? [1]; }
    function screenOf(id) { return names.find(n => all[n].includes(id)) ?? ""; }

    Process {
        id: reader
        running: true
        command: ["hyprctl", "-j", "workspacerules"]
        stdout: StdioCollector {
            onStreamFinished: root.rules = Logic.spaceRules(text, Hyprland.monitors.values.map(m => ({ name: m.name, about: m.description ?? "" })))
        }
    }
    Connections {
        target: Hyprland
        function onRawEvent(event) { if (/^(monitoradded|monitorremoved|configreloaded)$/.test(event.name)) again.restart(); }
    }
    Timer { id: again; interval: 800; onTriggered: reader.running = true }
}
