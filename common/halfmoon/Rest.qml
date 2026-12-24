pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// When the computer rests: what you chose in the Sleep window, and otherwise
// what config.json says. Minutes, 0 for never.
Singleton {
    id: root

    readonly property var mine: Settings.rest
    readonly property real lock: mine.lock ?? Config.lockAfter
    readonly property real screen: mine.screen ?? Config.screenOffAfter
    readonly property real battery: mine.battery ?? Config.sleepAfter
    readonly property real plugged: mine.plugged ?? 0
    function choose(what, minutes) { Settings.rest = Object.assign({}, mine, { [what]: minutes }); }

    // Stay awake, for some time or until you turn it off.
    property real until: 0
    property real now: Date.now()
    function stay(minutes) {
        now = Date.now();
        until = minutes > 0 ? now + minutes * 60000 : 0;
        Tools.awake = true;
    }
    function rest() {
        until = 0;
        Tools.awake = false;
    }
    readonly property string left: {
        const m = Math.max(1, Math.ceil((until - now) / 60000));
        return m >= 60 ? Math.floor(m / 60) + " h " + String(m % 60).padStart(2, "0") : m + " min";
    }
    // The clock, not a long timer: a timer would stop while the computer sleeps.
    Timer {
        running: Tools.awake && root.until > 0
        interval: 10000
        repeat: true
        onTriggered: {
            root.now = Date.now();
            if (root.now >= root.until)
                root.rest();
        }
    }
    Connections {
        target: Tools
        function onAwakeChanged() { if (!Tools.awake) root.until = 0; }
    }

    // Closing the lid does nothing while this runs.
    Process {
        running: Settings.lidOpen
        command: ["systemd-inhibit", "--what=handle-lid-switch", "--who=halfmoon", "--why=Keep going with the lid closed", "sleep", "infinity"]
    }

    function sleepNow() { Quickshell.execDetached(["systemctl", "suspend"]); }
}
