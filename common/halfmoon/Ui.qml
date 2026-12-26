pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Hyprland

// Which panel is open, and on which screen.
Singleton {
    id: root

    property string panel: ""
    property string screen: ""
    property bool assistant: false
    property string assistantScreen: ""
    property string centerTab: "Notifications"     // or "Clipboard"
    property bool calendarWindow: false
    property bool monitorWindow: false
    property bool mixerWindow: false
    property bool networkWindow: false
    property bool filesWindow: false
    // Where Files opens, once: { path, picked }
    property var filesAt: null
    function openFiles(path, picked) {
        // Opened again, so it comes to the workspace you are on.
        filesWindow = false;
        filesAt = { path: path, picked: picked };
        Qt.callLater(() => filesWindow = true);
    }
    // The page of the Command Center that is open, or "" when it is closed.
    property string command: ""
    property string lastCommand: "focus"
    onCommandChanged: if (command !== "") lastCommand = command
    function toggleCommand(name) { command = command === name ? "" : name; }
    property string shortcutsTab: Touch.tablet ? "touch" : "keys"
    function toggleShortcuts(tab) {
        const there = command === "shortcuts" && shortcutsTab === tab;
        shortcutsTab = tab;
        command = there ? "" : "shortcuts";
    }
    // The shell's own windows by one name, for the assistant: "filesWindow", or
    // "command:print" for a page.
    function shown(name) { return name.startsWith("command:") ? command === name.slice(8) : name !== "" && !!root[name]; }
    function show(name, yes) {
        if (name.startsWith("command:"))
            command = yes ? name.slice(8) : "";
        else
            root[name] = yes;
    }
    property bool quick: false         // the quick question box
    onQuickChanged: if (quick) letGo()
    property bool locked: false
    property string osd: ""
    property string overview: ""       // the screen that shows all windows
    property string launcherMode: ""   // where the launcher opens, once

    signal lockRequested()
    signal practiceRequested()

    readonly property string mainScreen: {
        const names = Quickshell.screens.map(s => s.name);
        if (names.includes(Settings.mainScreen))
            return Settings.mainScreen;
        return names.includes(Config.mainScreen) ? Config.mainScreen : names[0] ?? "";
    }

    function focusedScreen() { return Hyprland.focusedMonitor?.name ?? mainScreen; }
    function isMain(name) { return name === mainScreen; }

    // First workspace of a screen and how many it has. The main screen comes first.
    function firstWorkspace(name) {
        if (Quickshell.screens.length < 2)
            return 1;
        const order = [mainScreen].concat(Quickshell.screens.map(s => s.name).filter(n => n !== mainScreen));
        return 1 + Math.max(0, order.indexOf(name)) * Config.workspacesPerScreen;
    }
    function workspaceCount() { return Config.workspacesPerScreen * (Quickshell.screens.length < 2 ? 2 : 1); }

    function toggle(name, on) {
        if (panel === name && screen === on) {
            panel = "";
            return;
        }
        screen = on;
        panel = name;
    }
    function close() { panel = ""; }
    function toggleOverview(on) {
        close();
        overview = overview === "" ? on : "";
    }
    function toggleQuick() {
        close();
        quick = !quick;
    }
    function openLauncher(on, mode) {
        launcherMode = mode;
        screen = on;
        panel = "launcher";
    }
    function openClipboard(on) {
        centerTab = "Clipboard";
        screen = on;
        panel = "center";
    }
    // Another program needs the mouse and keyboard, for example to select an area.
    signal letGo()
    property bool carrying: false      // the assistant is opening under a file you hold
    function toggleAssistant(on) {
        if (assistant && assistantScreen === on) {
            assistant = false;
            return;
        }
        assistantScreen = on;
        assistant = true;
    }
    // Opens it on one of its pages: "manner", "models", "folders"...
    signal assistantAsked(string page)
    function openAssistant(page) {
        close();
        assistantScreen = focusedScreen();
        assistant = true;
        Qt.callLater(() => assistantAsked(page));
    }
    function flash(kind) {
        osd = kind;
        osdTimer.restart();
    }
    Timer {
        id: osdTimer
        interval: 1300
        onTriggered: root.osd = ""
    }
}
