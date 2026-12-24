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
    property bool gesturesWindow: false
    property bool sleepWindow: false
    property bool printWindow: false
    property bool systemWindow: false
    property bool screensWindow: false
    property bool phoneWindow: false
    property bool focusWindow: false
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
