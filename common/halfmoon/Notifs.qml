pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Services.Notifications

// Shows the notifications of every app. They pop up under the half moon one
// after the other, and stay in the control centre until you dismiss them.
Singleton {
    id: root

    readonly property var list: server.trackedNotifications.values.slice().reverse()
    property var waiting: []           // to pop up, oldest first
    // An urgent one stays up until you deal with it, but lets others pass first.
    readonly property var toast: waiting.find(n => !urgent(n)) ?? waiting[0] ?? null
    property bool held: false          // the mouse is on it
    property var times: ({})           // id -> when it came
    property string rival: ""          // another notification program that is in the way
    property int rivalId: 0

    function urgent(n) { return n.run ? !!n.stay : n.urgency === NotificationUrgency.Critical; }
    function clear() {
        for (const n of server.trackedNotifications.values.slice())
            n.dismiss();
    }
    // A message from the shell itself. "run" is what a click does.
    // A small one is shorter, and never gets in the way of a real notification.
    // One that stays is up until you click it, and comes even in silent mode.
    function say(icon, title, body, run, small, stay) {
        if ((Settings.silent && !stay) || (small && toast && !toast.small && !urgent(toast)))
            return;
        waiting = waiting.filter(n => !n.small).concat([{ icon: icon, summary: title, body: body, run: run ?? (() => {}), small: !!small, stay: !!stay }]);
    }
    function show(n) {
        if (Settings.silent && !urgent(n))
            return;
        if (waiting.includes(n)) {
            if (toast === n)
                count();
            return;
        }
        // After a flood only the newest pop up. The rest is in the control centre.
        const calm = waiting.filter(x => !urgent(x));
        waiting = waiting.filter(x => urgent(x) || calm.length < 5 || x !== calm[1]).concat([n]);
    }
    function drop(n) { waiting = waiting.filter(x => x !== n); }

    // A click on it: what the app offers for that, or else its window.
    function open(n) {
        drop(n);
        if (n.run) {
            n.run();
            return;
        }
        const main = Array.from(n.actions ?? []).find(a => a.identifier === "default");
        if (main) {
            main.invoke();
            return;
        }
        const ids = [n.desktopEntry, n.appName].filter(x => x).map(x => x.toLowerCase());
        Hyprland.toplevels.values.find(w => ids.includes((w.wayland?.appId ?? "").toLowerCase()))?.wayland?.activate();
        n.dismiss();
    }
    function close(n) {
        drop(n);
        if (!n.run)
            n.dismiss();
    }
    function buttons(n) {
        return n && !n.run ? Array.from(n.actions ?? []).filter(a => a.identifier !== "default" && a.text !== "").slice(0, 3) : [];
    }
    function press(n, action) {
        drop(n);
        action.invoke();
    }
    function picture(n) {
        if (!n || n.run)
            return "";
        for (const p of [n.image, n.appIcon]) {
            // Never from the internet: that would tell the sender you saw it.
            if (/^(file:|image:)/.test(p ?? ""))
                return p;
            if ((p ?? "").startsWith("/"))
                return "file://" + p.split("/").map(encodeURIComponent).join("/");
            const found = p && !p.includes(":") ? Quickshell.iconPath(p, true) : "";
            if (found)
                return found;
        }
        return "";
    }
    function plain(text) {
        return (text ?? "").replace(/<[^>]*>/g, "").replace(/&lt;/g, "<").replace(/&gt;/g, ">").replace(/&quot;/g, '"')
            .replace(/&#0?39;|&apos;/g, "'").replace(/&amp;/g, "&").replace(/\s+/g, " ").trim();
    }
    function when(n) { return times[n.id] ? Qt.formatDateTime(times[n.id], Config.clock24 ? "HH:mm" : "h:mm AP") : ""; }

    NotificationServer {
        id: server
        actionsSupported: true
        imageSupported: true
        persistenceSupported: true
        keepOnReload: true
        onNotification: n => {
            n.tracked = true;
            root.times = Object.assign({}, root.times, { [n.id]: new Date() });
            if (!n.lastGeneration)
                root.show(n);
        }
    }
    // An app can close or change its notification later, like a download that ends.
    Variants {
        model: server.trackedNotifications.values
        Connections {
            required property var modelData
            target: modelData
            ignoreUnknownSignals: true
            function onClosed() { root.drop(modelData); }
            function onSummaryChanged() { root.show(modelData); }
            function onBodyChanged() { root.show(modelData); }
        }
    }
    // How long it stays: the app's own wish, within reason, and shorter when
    // others are waiting. It waits while the mouse is on it.
    function count() {
        const n = toast;
        if (!n || held || urgent(n)) {
            hide.stop();
            return;
        }
        const wish = n.expireTimeout > 0 ? Math.max(3, Math.min(15, n.expireTimeout)) : 6;
        hide.interval = n.small ? 2200 : (waiting.length > 1 ? Math.min(3, wish) : wish) * 1000;
        hide.restart();
    }
    onToastChanged: count()
    onHeldChanged: count()
    Timer {
        id: hide
        onTriggered: {
            const n = root.toast;
            root.drop(n);
            if (n && !n.run && n.transient)
                n.expire();
        }
    }

    // Only one program can receive notifications. If another one was first, such
    // as dunst, the control centre says so and offers to take over.
    function look() { finder.running = true; }
    function takeOver() {
        Quickshell.execDetached(["sh", Quickshell.shellPath("scripts/rival.sh"), "stop", String(rivalId)]);
        again.restart();
    }
    Timer {
        id: again
        interval: 2500
        running: true
        onTriggered: root.look()
    }
    Process {
        id: finder
        command: ["sh", Quickshell.shellPath("scripts/rival.sh"), "find"]
        stdout: StdioCollector {
            onStreamFinished: {
                const [id, name] = text.trim().split(" ");
                root.rivalId = Number(id) || 0;
                root.rival = root.rivalId && root.rivalId !== Quickshell.processId ? name || "Another program" : "";
            }
        }
    }
}
