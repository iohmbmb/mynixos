pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Notifications

Singleton {
    id: root

    readonly property var list: server.trackedNotifications.values.slice().reverse()
    property var toast: null

    function clear() {
        for (const n of server.trackedNotifications.values.slice())
            n.dismiss();
    }
    // A message from the shell itself. "run" is what a click does.
    // A small one is shorter, and never pushes a real notification away.
    function say(icon, title, body, run, small) {
        if (Settings.silent || (small && toast && !toast.small))
            return;
        toast = { icon: icon, summary: title, body: body, run: run, small: !!small };
        hide.interval = small ? 2200 : 5000;
        hide.restart();
    }
    function open(n) {
        if (n.run) {
            toast = null;
            n.run();
            return;
        }
        const main = n.actions.find(a => a.identifier === "default") ?? n.actions[0];
        if (main)
            main.invoke();
        else
            n.dismiss();
    }
    function plain(text) { return text.replace(/<[^>]*>/g, "").replace(/\s+/g, " ").trim(); }

    NotificationServer {
        id: server
        actionsSupported: true
        imageSupported: true
        keepOnReload: true
        onNotification: n => {
            n.tracked = true;
            if (Settings.silent && n.urgency !== NotificationUrgency.Critical || n.lastGeneration)
                return;
            root.toast = n;
            hide.interval = 5000;
            hide.restart();
        }
    }
    Timer {
        id: hide
        interval: 5000
        onTriggered: root.toast = null
    }
    Connections {
        target: root.toast && !root.toast.run ? root.toast : null
        ignoreUnknownSignals: true
        function onClosed() { root.toast = null; }
    }
}
