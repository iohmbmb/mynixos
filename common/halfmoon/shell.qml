//@ pragma UseQApplication
import QtQuick
import Quickshell
import Quickshell.Io

ShellRoot {
    Variants {
        model: Quickshell.screens
        Backdrop {}
    }
    Variants {
        model: Quickshell.screens
        Reserve {}
    }
    Variants {
        model: Quickshell.screens
        Reserve { side: "left" }
    }
    Variants {
        model: Quickshell.screens
        Overlay {}
    }

    Idle {}
    Lock { id: lockScreen }
    Connections {
        target: Ui
        function onLockRequested() { lockScreen.lock(); }
        function onPracticeRequested() { lockScreen.practise(); }
    }

    LazyLoader {
        active: Ui.calendarWindow
        CalendarWindow {}
    }
    LazyLoader {
        active: Ui.monitorWindow
        MonitorWindow {}
    }
    LazyLoader {
        active: Ui.mixerWindow
        MixerWindow {}
    }
    LazyLoader {
        active: Ui.networkWindow
        NetworkWindow {}
    }
    LazyLoader {
        active: Ui.filesWindow
        FilesWindow {}
    }
    LazyLoader {
        active: Ui.denWindow
        DenWindow {}
    }
    LazyLoader {
        active: Ui.newsWindow
        NewsWindow {}
    }
    LazyLoader {
        active: News.here
        NewsBring {}
    }
    LazyLoader {
        active: Chooser.request !== null
        FilesWindow { choice: Chooser.request }
    }

    LazyLoader {
        active: Ui.command !== ""
        CommandWindow {}
    }
    LazyLoader {
        active: Ui.quick && !Ui.locked
        Quick {}
    }
    LazyLoader {
        active: Ui.overview !== "" && !Ui.locked
        Overview {}
    }
    LazyLoader {
        active: Pal.out && !Pal.hidden
        Stroll {}
    }
    // By its file name, so a Quickshell without this part still starts.
    LazyLoader {
        active: Config.passwordPrompts
        source: "Prompt.qml"
    }
    // These listen from the start.
    readonly property bool touch: Touch.active
    readonly property int timers: Reminders.timers.length
    readonly property bool screens: Screens.known
    readonly property bool phone: Phone.on
    readonly property bool focus: Focus.on
    readonly property bool pal: Pal.walks
    readonly property bool news: News.on
    readonly property int apps: AppSize.width
    readonly property bool tone: Tone.wanted
    readonly property bool warm: Warm.on
    readonly property string holidays: Holidays.key
    readonly property string paint: Paint.kitty
    readonly property string chooser: Chooser.last

    // qs ipc -c halfmoon call shell toggle launcher
    IpcHandler {
        target: "shell"
        function toggle(panel: string): void { Ui.toggle(panel, Ui.focusedScreen()); }
        function quick(): void { Ui.toggleQuick(); }
        function routine(name: string): void { Routines.run(name); }
        function assistant(): void { Ui.toggleAssistant(Ui.focusedScreen()); }
        function clipboard(): void { Ui.openClipboard(Ui.focusedScreen()); }
        function close(): void { Ui.close(); }
        function calendar(): void { Ui.calendarWindow = !Ui.calendarWindow; }
        function monitor(): void { Ui.monitorWindow = !Ui.monitorWindow; }
        function mixer(): void { Ui.mixerWindow = !Ui.mixerWindow; }
        function network(): void { Ui.networkWindow = !Ui.networkWindow; }
        function files(): void { Ui.filesWindow = !Ui.filesWindow; }
        function gestures(): void { Ui.toggleShortcuts("touch"); }
        function shortcuts(): void { Ui.toggleShortcuts("keys"); }
        function sleep(): void { Ui.toggleCommand("sleep"); }
        function printer(): void { Ui.toggleCommand("print"); }
        function commandCenter(): void { Ui.toggleCommand(Ui.command || "settings"); }
        function system(): void { Ui.toggleCommand("system"); }
        function screens(): void { Ui.toggleCommand("screens"); }
        function settings(): void { Ui.toggleCommand("settings"); }
        function den(): void { Ui.denWindow = !Ui.denWindow; }
        function news(): void { Ui.newsWindow ? Ui.newsWindow = false : News.open(); }
        function nival(): void { Pal.out ? Pal.home() : Pal.call(false); }
        function phone(): void { Ui.toggleCommand("phone"); }
        function focusTimer(): void { Ui.denWindow = !Ui.denWindow; }
        function keyboard(): void { Touch.perform("keyboard"); }
        function overview(): void { Ui.toggleOverview(Ui.focusedScreen()); }
        function keys(): void { Ui.openLauncher(Ui.focusedScreen(), "Keys"); }
        function emoji(): void { Ui.openLauncher(Ui.focusedScreen(), "Emoji"); }
        function askScreen(): void { Ollama.explainScreen(""); }
        function lock(): void { Ui.lockRequested(); }
        // Opens by itself after 30 seconds, whatever happens.
        function practiceLock(): void { Ui.practiceRequested(); }
    }
    // Other apps, through scripts/choose.sh.
    IpcHandler {
        target: "choose"
        function ask(id: string, multiple: string, directory: string, save: string, path: string): string {
            return Chooser.ask(id, multiple === "1", directory === "1", save === "1", path) ? "ok" : "busy";
        }
        function alive(id: string): string { return Chooser.request?.id === id ? "yes" : "no"; }
        function folder(address: string): string { return Chooser.open(address) ? "ok" : "no"; }
    }
    IpcHandler {
        target: "audio"
        function up(): void { Audio.setSound(Audio.sound + 0.05); Ui.flash("sound"); }
        function down(): void { Audio.setSound(Audio.sound - 0.05); Ui.flash("sound"); }
        function mute(): void { Audio.toggleSound(); Ui.flash("sound"); }
        function muteMic(): void { Audio.toggleMic(); Ui.flash("mic"); }
    }
    IpcHandler {
        target: "light"
        function up(): void { Brightness.set(0, Brightness.level + 0.05); Ui.flash("light"); }
        function down(): void { Brightness.set(0, Brightness.level - 0.05); Ui.flash("light"); }
    }
}
