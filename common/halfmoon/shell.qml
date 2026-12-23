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
        active: Ui.gesturesWindow
        GesturesWindow {}
    }
    // Listens for gestures from the start.
    readonly property bool touch: Touch.active

    // qs ipc -c halfmoon call shell toggle launcher
    IpcHandler {
        target: "shell"
        function toggle(panel: string): void { Ui.toggle(panel, Ui.focusedScreen()); }
        function assistant(): void { Ui.toggleAssistant(Ui.focusedScreen()); }
        function clipboard(): void { Ui.openClipboard(Ui.focusedScreen()); }
        function close(): void { Ui.close(); }
        function calendar(): void { Ui.calendarWindow = !Ui.calendarWindow; }
        function monitor(): void { Ui.monitorWindow = !Ui.monitorWindow; }
        function mixer(): void { Ui.mixerWindow = !Ui.mixerWindow; }
        function network(): void { Ui.networkWindow = !Ui.networkWindow; }
        function files(): void { Ui.filesWindow = !Ui.filesWindow; }
        function gestures(): void { Ui.gesturesWindow = !Ui.gesturesWindow; }
        function keyboard(): void { Touch.perform("keyboard"); }
        function askScreen(): void { Ollama.explainScreen(""); }
        function lock(): void { Ui.lockRequested(); }
        // Opens by itself after 30 seconds, whatever happens.
        function practiceLock(): void { Ui.practiceRequested(); }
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
