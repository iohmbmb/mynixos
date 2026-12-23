import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.UPower

// Looks after the computer when you do not: locks, turns the screens off, goes
// to sleep on battery, and warns when the battery runs low. Videos and calls
// hold it back, and so does "Stay awake". The times are in config.json.
Scope {
    id: root

    readonly property var battery: UPower.displayDevice
    readonly property bool portable: battery?.isLaptopBattery ?? false
    readonly property bool allowed: !Tools.awake && !Tools.recording

    IdleMonitor {
        enabled: root.allowed && Config.lockAfter > 0 && !Ui.locked
        timeout: Math.max(0.5, Config.lockAfter) * 60
        onIsIdleChanged: if (isIdle) Ui.lockRequested()
    }
    // A locked screen has nothing to show, so it goes dark after a minute.
    IdleMonitor {
        id: dark
        property bool off: false
        enabled: (root.allowed || Ui.locked) && Config.screenOffAfter > 0
        respectInhibitors: !Ui.locked
        timeout: Ui.locked ? 60 : Math.max(0.5, Config.screenOffAfter) * 60
        onIsIdleChanged: {
            if (isIdle === off)
                return;
            off = isIdle;
            Hypr.screens(!isIdle);
        }
    }
    IdleMonitor {
        enabled: root.allowed && root.portable && UPower.onBattery && Config.sleepAfter > 0
        timeout: Math.max(1, Config.sleepAfter) * 60
        onIsIdleChanged: if (isIdle) Quickshell.execDetached(["systemctl", "suspend"])
    }

    // Closing the lid or choosing sleep: the lock goes up first. Sleep waits for
    // a moment while "holder" runs, and holder ends once the lock is there.
    Process {
        id: holder
        running: true
        command: ["systemd-inhibit", "--what=sleep", "--mode=delay", "--who=halfmoon", "--why=Lock the screen first", "sleep", "infinity"]
    }
    Process {
        running: true
        command: ["gdbus", "monitor", "--system", "--dest", "org.freedesktop.login1", "--object-path", "/org/freedesktop/login1"]
        stdout: SplitParser {
            onRead: line => {
                if (!line.includes("PrepareForSleep"))
                    return;
                if (line.includes("true")) {
                    Ui.lockRequested();
                    letGo.restart();
                } else {
                    holder.running = true;
                    Hypr.screens(true);
                    dark.off = false;
                }
            }
        }
    }
    Timer {
        id: letGo
        interval: 600
        onTriggered: holder.running = false
    }

    // Once at each step down, and again only after it has been charged.
    property int step: 0
    readonly property real level: Math.round((battery?.percentage ?? 1) * 1000) / 10
    readonly property bool draining: portable && UPower.onBattery
    onLevelChanged: warn()
    onDrainingChanged: warn()
    function warn() {
        if (!draining) {
            step = 0;
            return;
        }
        // Right after starting, the level is not known yet.
        if (level < 1)
            return;
        const now = level <= 7 ? 2 : level <= 15 ? 1 : 0;
        if (now <= step)
            return;
        step = now;
        const left = battery.timeToEmpty > 0 ? "About " + Math.max(1, Math.round(battery.timeToEmpty / 60)) + " min left" : "Plug it in soon";
        Notifs.say("bat", (now === 2 ? "Battery almost empty: " : "Battery low: ") + Math.round(level) + "%", left, null, false, now === 2);
    }
}
