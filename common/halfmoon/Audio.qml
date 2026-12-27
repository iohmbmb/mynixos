pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Pipewire

Singleton {
    id: root

    readonly property var output: Pipewire.defaultAudioSink
    readonly property var input: Pipewire.defaultAudioSource
    readonly property var outputs: Pipewire.nodes.values.filter(n => n.audio && n.isSink && !n.isStream && !root.own(n))
    readonly property var apps: Pipewire.nodes.values.filter(n => n.audio && n.isSink && n.isStream && !root.own(n))
    readonly property var inputs: Pipewire.nodes.values.filter(n => n.audio && !n.isSink && !n.isStream)
    // The tone filter and the ears of the mixer are no apps of yours.
    function own(node) { return /^halfmoon-/.test(node.name); }
    // Apps that listen to a microphone. The mixer's own level meters are left out.
    readonly property var listeners: Pipewire.nodes.values.filter(n => n.audio && !n.isSink && n.isStream && !root.own(n) && !/quickshell|peak/i.test(n.name))

    readonly property real sound: output?.audio?.volume ?? 0
    readonly property bool soundMuted: output?.audio?.muted ?? false
    readonly property real mic: input?.audio?.volume ?? 0
    readonly property bool micMuted: input?.audio?.muted ?? false
    readonly property bool headphones: /head|bluez|buds/i.test(label(output) + (output?.name ?? ""))

    // Volume and mute only work on devices that are tracked.
    PwObjectTracker { objects: [root.output, root.input].concat(root.outputs, root.apps, root.inputs, root.listeners).filter(n => n) }

    function label(node) { return node?.description || node?.nickname || node?.name || "Unknown"; }
    function appLabel(node) { return node?.properties?.["application.name"] || label(node); }
    function set(node, v) {
        if (!node?.audio)
            return;
        node.audio.muted = false;
        node.audio.volume = Math.max(0, Math.min(1, v));
    }
    function flip(node) {
        if (node?.audio)
            node.audio.muted = !node.audio.muted;
    }
    function setSound(v) { set(output, v); }
    function setMic(v) { set(input, v); }
    function toggleSound() { flip(output); }
    function toggleMic() { flip(input); }
    function use(node) {
        if (node.isSink)
            Pipewire.preferredDefaultAudioSink = node;
        else
            Pipewire.preferredDefaultAudioSource = node;
    }
    function glyph(node) {
        const name = label(node) + " " + (node?.name ?? "");
        if (/head|bluez|buds/i.test(name)) return "head";
        if (/hdmi|displayport/i.test(name)) return "screen";
        return node?.isSink ? "speaker" : "mic";
    }

    // One channel at a time, or all of them back to the same level.
    function setChannel(node, index, v) {
        const all = Array.from(node.audio.volumes);
        all[index] = Math.max(0, Math.min(1, v));
        node.audio.volumes = all;
    }
    function evenOut(node) {
        const all = Array.from(node.audio.volumes);
        const middle = all.reduce((a, b) => a + b, 0) / all.length;
        node.audio.volumes = all.map(() => middle);
    }

    // Which device an app is connected to right now.
    function deviceOf(app) {
        const links = Pipewire.linkGroups.values;
        // With a tone set, apps go through that filter to the output in use.
        if (app.isSink) {
            const to = links.find(l => l.source === app && l.target?.isSink && !l.target.isStream)?.target ?? null;
            return to && own(to) ? output : to;
        }
        return links.find(l => l.target === app && !l.source?.isStream)?.source ?? null;
    }
    // Listening to a Bluetooth microphone would drop the headset to call quality.
    function mayHear(node) { return node?.isSink || !/bluez/i.test((node?.name ?? "") + " " + (node?.isStream ? deviceOf(node)?.name ?? "" : "")); }
    // Sends one app to a device. Without a device, it follows the default again.
    function send(app, device) {
        const base = ["pw-metadata", "-n", "default"];
        Quickshell.execDetached(device ? base.concat([String(app.id), "target.object", device.name, "Spa:String"])
            : base.concat(["-d", String(app.id), "target.object"]));
    }
}
