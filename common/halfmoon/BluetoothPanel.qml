import QtQuick
import Quickshell.Bluetooth

Column {
    id: root
    width: 328
    spacing: 4

    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property bool on: adapter?.enabled ?? false
    readonly property var devices: (adapter?.devices.values ?? []).filter(d => d.paired || d.connected || (adapter.discovering && d.deviceName))
        .sort((a, b) => (b.connected - a.connected) || (b.paired - a.paired) || a.name.localeCompare(b.name)).slice(0, 8)

    function glyph(d) {
        if (/head|audio/.test(d.icon)) return "head";
        if (/phone/.test(d.icon)) return "win";
        if (/gaming|input/.test(d.icon)) return "grid";
        return "bt";
    }
    function status(d) {
        if (d.pairing) return "Pairing";
        if (d.connected) return d.batteryAvailable ? Math.round(d.battery * 100) + "% battery" : "Connected";
        return d.paired ? "Connect" : "Pair";
    }

    ToggleRow {
        width: parent.width
        text: "Bluetooth"
        on: root.on
        onFlipped: if (root.adapter) root.adapter.enabled = !root.adapter.enabled
    }
    Item { width: 1; height: 2 }
    Repeater {
        model: root.on ? root.devices : []
        ListRow {
            required property var modelData
            width: root.width
            icon: root.glyph(modelData)
            text: modelData.name || modelData.address
            note: root.status(modelData)
            chosen: modelData.connected
            onClicked: {
                if (modelData.connected) {
                    modelData.disconnect();
                } else if (modelData.paired) {
                    modelData.connect();
                } else {
                    modelData.trusted = true;
                    modelData.pair();
                }
            }
        }
    }
    Label {
        visible: !root.on
        width: parent.width
        wrapMode: Text.WordWrap
        text: "Bluetooth is off. Turn it on to see your devices."
        color: Theme.dim
    }
    Item { width: 1; height: 2 }
    TextButton {
        visible: root.on
        width: parent.width
        text: root.adapter?.discovering ? "Stop looking" : "Add a device"
        onClicked: root.adapter.discovering = !root.adapter.discovering
    }
    Component.onDestruction: if (adapter?.discovering) adapter.discovering = false
}
