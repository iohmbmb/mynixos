pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import "lib/logic.js" as Logic

// Touchscreen gestures, tablet mode and the on-screen keyboard. A small helper,
// scripts/touch.c, reads the touchscreen. This decides what each gesture does.
Singleton {
    id: root

    property bool installed: false     // halfmoon.touch.enable is on for this computer
    property bool found: false         // a touchscreen
    property bool foldable: false      // a switch that says when it is folded
    property bool tablet: false
    readonly property bool active: installed && found && (tablet || Settings.touchAlways)
    property bool practise: false      // the Gestures window: show them, do nothing
    property string last: ""

    // Written as you see them, whichever way the screen is turned.
    readonly property var gestures: [
        { id: "edge bottom", group: "One finger, from the edge", name: "Up from the bottom" },
        { id: "edge top", group: "One finger, from the edge", name: "Down from the top" },
        { id: "edge left", group: "One finger, from the edge", name: "In from the left" },
        { id: "edge right", group: "One finger, from the edge", name: "In from the right" },
        { id: "swipe 2 down", group: "Two fingers, long and quick", name: "Down" },
        { id: "swipe 2 up", group: "Two fingers, long and quick", name: "Up" },
        { id: "swipe 2 left", group: "Two fingers, long and quick", name: "Left" },
        { id: "swipe 2 right", group: "Two fingers, long and quick", name: "Right" },
        { id: "swipe 3 left", group: "Three fingers", name: "Left" },
        { id: "swipe 3 right", group: "Three fingers", name: "Right" },
        { id: "swipe 3 up", group: "Three fingers", name: "Up" },
        { id: "swipe 3 down", group: "Three fingers", name: "Down" },
        { id: "swipe 4 left", group: "Four fingers", name: "Left" },
        { id: "swipe 4 right", group: "Four fingers", name: "Right" },
        { id: "swipe 4 up", group: "Four fingers", name: "Up" },
        { id: "swipe 4 down", group: "Four fingers", name: "Down" }
    ]
    readonly property var usual: ({
        "edge bottom": "keyboard", "edge top": "calendar", "edge left": "assistant", "edge right": "center",
        "swipe 2 down": "close",
        "swipe 4 up": "overview", "swipe 3 left": "next", "swipe 3 right": "previous", "swipe 3 up": "launcher", "swipe 3 down": "back"
    })
    readonly property var actions: [
        { id: "", name: "Nothing" },
        { id: "keyboard", name: "Keyboard" },
        { id: "next", name: "Next workspace" },
        { id: "previous", name: "Previous workspace" },
        { id: "launcher", name: "Launcher" },
        { id: "overview", name: "All windows" },
        { id: "assistant", name: "Assistant" },
        { id: "center", name: "Control centre" },
        { id: "calendar", name: "Calendar" },
        { id: "files", name: "Files" },
        { id: "wallpaper", name: "Wallpaper" },
        { id: "back", name: "Close panels" },
        { id: "fullscreen", name: "Full screen" },
        { id: "close", name: "Close" },
        { id: "play", name: "Play or pause" },
        { id: "rotation", name: "Hold the rotation" },
        { id: "lock", name: "Lock" }
    ]
    function actionOf(gesture) { return Settings.gestures[gesture] ?? usual[gesture] ?? ""; }
    function nameOf(action) {
        if (action.startsWith("app:"))
            return DesktopEntries.applications.values.find(e => e.id === action.slice(4))?.name ?? "An app that is gone";
        return actions.find(a => a.id === action)?.name ?? "Nothing";
    }
    function choose(gesture, action) { Settings.gestures = Object.assign({}, Settings.gestures, { [gesture]: action }); }

    // The laptop's own screen, which is the one you touch.
    readonly property string screen: Quickshell.screens.map(s => s.name).find(n => /^(eDP|LVDS|DSI)/.test(n)) ?? Ui.mainScreen
    readonly property var monitor: Hyprland.monitors.values.find(m => m.name === screen) ?? null

    function hear(line) {
        const [word, rest] = [line.split(" ")[0], line.slice(line.indexOf(" ") + 1)];
        if (word === "touch") {
            found = rest === "1";
        } else if (word === "switch") {
            foldable = rest === "1";
            if (!foldable)
                tablet = false;
        } else if (word === "tablet") {
            tablet = rest === "1";
        } else if (word === "down") {
            // So a turned screen is known by the time the swipe ends.
            if (active || practise)
                Hyprland.refreshMonitors();
        } else if (word === "swipe" || word === "edge") {
            const gesture = Logic.turned(line, monitor?.lastIpcObject?.transform ?? 0);
            last = gesture;
            fade.restart();
            // Never from behind the lock screen.
            if (active && !practise && !Ui.locked)
                perform(actionOf(gesture));
        }
    }
    function perform(action) {
        if (action === "keyboard") keyboardUp ? hideKeyboard() : showKeyboard();
        else if (action === "next") step(1);
        else if (action === "previous") step(-1);
        else if (action === "launcher" || action === "center" || action === "wallpaper") Ui.toggle(action, screen);
        else if (action === "assistant") Ui.toggleAssistant(screen);
        else if (action === "calendar") Ui.calendarWindow = !Ui.calendarWindow;
        else if (action === "files") Ui.filesWindow = !Ui.filesWindow;
        else if (action === "back") {
            Ui.close();
            Ui.overview = "";
            Ui.assistant = false;
            hideKeyboard();
        } else if (action === "fullscreen") {
            const w = Hyprland.activeToplevel?.wayland;
            if (w)
                w.fullscreen = !w.fullscreen;
        } else if (action === "close") {
            // What is on top goes first, so a panel never costs you an app.
            if (Ui.overview !== "")
                Ui.overview = "";
            else if (Ui.panel !== "")
                Ui.close();
            else if (Ui.assistant)
                Ui.assistant = false;
            else if (keyboardUp)
                hideKeyboard();
            else
                Hyprland.activeToplevel?.wayland?.close();
        }
        else if (action === "play") Skills.playPause();
        else if (action === "overview") Ui.toggleOverview(screen);
        else if (action === "rotation") {
            Settings.rotate = !Settings.rotate;
            Notifs.say("screen", Settings.rotate ? "The screen turns with you" : "The screen stays as it is", "", null, true);
        } else if (action === "lock") Ui.lockRequested();
        else if (action.startsWith("app:")) {
            const entry = DesktopEntries.applications.values.find(e => e.id === action.slice(4));
            if (entry)
                Tools.launch(entry);
        }
    }
    // Stays within the workspaces of this screen, and stops at both ends.
    function step(by) {
        const first = Ui.firstWorkspace(screen);
        const now = monitor?.activeWorkspace?.id ?? first;
        const to = Math.max(first, Math.min(first + Ui.workspaceCount() - 1, now + by));
        if (to !== now)
            Hypr.show(to, screen);
    }
    Timer {
        id: fade
        interval: 1500
        onTriggered: root.last = ""
    }

    // In tablet mode the picture turns with you. Back in laptop mode it is upright.
    readonly property bool turning: installed && tablet && Settings.rotate
    property int held: 0               // how it is turned now
    property int wanted: 0
    onTabletChanged: if (!tablet) wanted = 0
    onWantedChanged: settle.restart()
    Timer {
        id: settle
        interval: 350                  // passing through is not turning
        onTriggered: {
            if (root.wanted === root.held)
                return;
            root.held = root.wanted;
            Hypr.turn(root.screen, root.held);
        }
    }
    Process {
        running: root.turning
        command: ["monitor-sensor", "--accel"]
        stdout: SplitParser {
            onRead: line => {
                const way = line.match(/orientation(?: changed)?: (normal|left-up|bottom-up|right-up)/);
                if (way && root.tablet)
                    root.wanted = ({ "normal": 0, "left-up": 1, "bottom-up": 2, "right-up": 3 })[way[1]];
            }
        }
    }

    // Longer swipes when set low, shorter when set high.
    readonly property real reach: 1.5 - Settings.touchSense
    onReachChanged: if (helper.running) again.restart()
    Timer {
        id: again
        interval: 800
        onTriggered: {
            helper.running = false;
            starter.restart();
        }
    }
    Timer {
        id: starter
        interval: 3000
        onTriggered: helper.running = true
    }
    Process {
        id: helper
        running: true
        command: ["sh", "-c", 'command -v halfmoon-touch >/dev/null || exit 0; echo here; exec halfmoon-touch "$1"', "_", root.reach.toFixed(2)]
        stdout: SplitParser {
            onRead: line => {
                if (line === "here")
                    root.installed = true;
                else
                    root.hear(line.trim());
            }
        }
        onExited: {
            root.found = false;
            root.tablet = false;
            if (root.installed)
                starter.restart();
        }
    }

    // The keyboard is wvkbd, in the shell's colours. It waits out of sight, so
    // it is there at once.
    property bool keyboardUp: false
    readonly property int keyboardHeight: Settings.touchKeyboard
    readonly property int room: keyboardUp ? keyboardHeight : 0     // what the drawers leave free
    function hex(c) { return String(c).slice(-6); }
    function showKeyboard() {
        if (!installed)
            return;
        keyboardUp = true;
        if (keys.running)
            keys.signal(12);     // SIGUSR2
        else
            keys.running = true;
    }
    function hideKeyboard() {
        keyboardUp = false;
        if (keys.running)
            keys.signal(10);     // SIGUSR1
    }
    onActiveChanged: {
        if (active) {
            keys.running = true;
        } else {
            keyboardUp = false;
            keys.running = false;
        }
    }
    onKeyboardHeightChanged: resize.restart()
    Timer {
        id: resize
        interval: 600
        onTriggered: if (keys.running) keys.running = false     // the next swipe starts it with the new height
    }
    Process {
        id: keys
        command: ["wvkbd-mobintl"].concat(root.keyboardUp ? [] : ["--hidden"]).concat(["-L", String(root.keyboardHeight), "-H", String(root.keyboardHeight), "-R", "10",
            "--fn", Config.font + " 16", "--bg", root.hex(Theme.deep), "--fg", root.hex(Theme.raised), "--fg-sp", root.hex(Theme.panel), "--press", root.hex(Theme.accent), "--text", root.hex(Theme.text)])
        onExited: root.keyboardUp = false
    }
}
