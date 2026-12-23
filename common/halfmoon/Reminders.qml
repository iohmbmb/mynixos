pragma Singleton
import QtQuick
import Quickshell
import "lib/logic.js" as Logic

// Tells you before an event starts, and when a timer is up. Timers are kept on
// disk, so they also survive a restart.
Singleton {
    id: root

    readonly property var timers: Settings.timers.slice().sort((a, b) => a.at - b.at)   // [{ id, at, text }]
    property var told: ({})            // events already announced
    property real now: Date.now()

    function set(minutes, text) {
        const t = { id: Shared.fresh(), at: Date.now() + Math.round(minutes * 60000), text: text.trim() };
        Settings.timers = Settings.timers.concat([t]);
        now = Date.now();
        return t;
    }
    function cancel(id) { Settings.timers = Settings.timers.filter(t => t.id !== id); }
    function left(t) {
        const s = Math.max(0, Math.round((t.at - now) / 1000));
        const m = Math.floor(s / 60);
        return m >= 60 ? Math.floor(m / 60) + " h " + String(m % 60).padStart(2, "0") : m >= 1 ? m + " min" : s + " s";
    }
    function hour(at) { return Qt.formatDateTime(new Date(at), Config.clock24 ? "HH:mm" : "h:mm AP"); }

    function look() {
        now = Date.now();
        for (const t of timers.filter(t => t.at <= now)) {
            cancel(t.id);
            const late = now - t.at > 90000;
            ring("timer", t.text || "Time is up", late ? "It was due at " + hour(t.at) : "Your timer is done", null);
        }
        if (Config.remindBefore <= 0)
            return;
        const today = new Date();
        for (const day of [today, new Date(today.getFullYear(), today.getMonth(), today.getDate() + 1)]) {
            for (const e of Agenda.on(day)) {
                if (e.minutes < 0)
                    continue;
                const start = new Date(day.getFullYear(), day.getMonth(), day.getDate(), 0, e.minutes).getTime();
                const name = e.day + " " + e.minutes + " " + e.title;
                if (told[name] || now < start - Config.remindBefore * 60000 || now > start + 60000)
                    continue;
                told[name] = true;
                const wait = Math.round((start - now) / 60000);
                ring("cal", e.title, (wait > 0 ? "In " + wait + " min, at " : "Now, at ") + Agenda.clock(e.minutes), () => Ui.calendarWindow = true);
            }
        }
    }
    function ring(icon, title, body, run) {
        Notifs.say(icon, title, body, run, false, true);
        if (!Settings.silent)
            Quickshell.execDetached(["pw-play", "--volume", "0.6", Quickshell.shellPath("sounds/chime.wav")]);
    }
    // Every second only while the last minute of a timer runs.
    Timer {
        interval: root.timers.length > 0 && root.timers[0].at - root.now < 61000 ? 1000 : 10000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: root.look()
    }
}
