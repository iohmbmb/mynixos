pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "lib/logic.js" as Logic

// NetworkManager, through nmcli.
Singleton {
    id: root

    property string kind: "offline"    // "wired", "wifi" or "offline"
    property string name: ""
    property bool wifiOn: false
    property bool hasWifi: false
    property var nearby: []            // { name, signal, active, known }
    property var known: []
    property var vpns: []              // { name, active }
    property var networks: []          // every Wi-Fi network around, with { secure } too
    property var saved: []             // { name, id, type, active, auto }
    property var links: []             // { device, type, state, connection, address, gateway, dns, mac, speed }
    property string asking: ""         // the network whose password is being typed
    property string problem: ""

    function refresh() {
        for (const p of [devices, connections, radio, scan, details])
            p.running = true;
    }
    function setWifi(on) { act(["nmcli", "radio", "wifi", on ? "on" : "off"]); }
    function setVpn(vpn) { act(["nmcli", "connection", vpn.active ? "down" : "up", "id", vpn.name]); }
    function join(network) {
        if (network.active)
            act(["nmcli", "connection", "down", "id", network.name]);
        else if (network.known)
            act(["nmcli", "connection", "up", "id", network.name]);
        else if (network.secure === false)
            act(["nmcli", "device", "wifi", "connect", network.name]);
        else {
            // The password is typed in the Network window.
            problem = "";
            asking = network.name;
            Ui.close();
            Ui.networkWindow = true;
        }
    }
    // The password goes through nmcli's own question, never on a command line,
    // where other programs could read it. A failed try leaves nothing behind.
    function joinWith(name, password) {
        if (action.running || password === "")
            return;
        problem = "";
        action.environment = { LC_ALL: "C", HALFMOON_KEY: password };
        action.command = ["sh", "-c", 'printf "%s\\n" "$HALFMOON_KEY" | env -u HALFMOON_KEY nmcli --ask device wifi connect "$1" || { nmcli connection delete id "$1" >/dev/null 2>&1; exit 1; }', "_", name];
        action.running = true;
    }
    function rescan() { act(["nmcli", "device", "wifi", "rescan"]); }
    function forget(connection) { act(["nmcli", "connection", "delete", "uuid", connection.id]); }
    function setAuto(connection) { act(["nmcli", "connection", "modify", "uuid", connection.id, "connection.autoconnect", connection.auto ? "no" : "yes"]); }
    function setLink(link) { act(["nmcli", "device", link.state === 100 ? "disconnect" : "connect", link.device]); }
    readonly property bool working: action.running

    function act(command) {
        if (action.running)
            return;
        problem = "";
        action.environment = { LC_ALL: "C" };
        action.command = command;
        action.running = true;
    }

    Process {
        id: action
        stderr: StdioCollector {
            onStreamFinished: {
                const said = text.trim().split("\n").pop().replace(/^Error: /, "");
                if (/secrets were required|password|psk/i.test(said))
                    root.problem = "Wrong password, try again";
                else
                    root.problem = said;
            }
        }
        onExited: code => {
            environment = { LC_ALL: "C" };
            if (code === 0) {
                root.asking = "";
                root.problem = "";
            }
            root.refresh();
        }
    }
    Ask {
        id: devices
        command: ["nmcli", "-t", "-f", "TYPE,STATE,CONNECTION", "device"]
        onDone: rows => {
            const up = rows.filter(r => r[1] === "connected");
            const link = up.find(r => r[0] === "ethernet") ?? up.find(r => r[0] === "wifi");
            root.kind = !link ? "offline" : link[0] === "wifi" ? "wifi" : "wired";
            root.name = link ? link[2] : "";
            root.hasWifi = rows.some(r => r[0] === "wifi");
        }
    }
    Ask {
        id: connections
        command: ["nmcli", "-t", "-f", "NAME,TYPE,ACTIVE,UUID,AUTOCONNECT", "connection", "show"]
        onDone: rows => {
            root.saved = rows.filter(r => r[1] !== "loopback" && r[1] !== "bridge" && r[1] !== "tun")
                .map(r => ({ name: r[0], type: r[1], active: r[2] === "yes", id: r[3], auto: r[4] === "yes" }));
            root.known = rows.filter(r => r[1] === "802-11-wireless").map(r => r[0]);
            root.vpns = rows.filter(r => r[1] === "vpn" || r[1] === "wireguard").map(r => ({ name: r[0], active: r[2] === "yes" }));
        }
    }
    Ask {
        id: radio
        command: ["nmcli", "-t", "-f", "WIFI", "radio"]
        onDone: rows => root.wifiOn = rows[0]?.[0] === "enabled"
    }
    Ask {
        id: scan
        command: ["nmcli", "-t", "-f", "IN-USE,SIGNAL,SSID,SECURITY", "device", "wifi", "list"]
        onDone: rows => {
            const best = {};
            for (const r of rows) {
                if (!r[2])
                    continue;
                const old = best[r[2]];
                const now = { name: r[2], signal: Number(r[1]), active: r[0] === "*", known: root.known.includes(r[2]), secure: !!r[3] && r[3] !== "--" };
                if (!old || now.active || (!old.active && now.signal > old.signal))
                    best[r[2]] = now;
            }
            root.networks = Object.values(best).sort((a, b) => (b.active - a.active) || (b.known - a.known) || (b.signal - a.signal));
            root.nearby = root.networks.slice(0, 6);
        }
    }

    Ask {
        id: details
        command: ["nmcli", "-t", "-f", "GENERAL,CAPABILITIES,IP4", "device", "show"]
        onDone: rows => root.links = Logic.devices(rows).filter(d => d.type === "ethernet" || d.type === "wifi")
    }

    // Speaks up the moment something connects or drops.
    Process {
        running: true
        command: ["nmcli", "monitor"]
        stdout: SplitParser { onRead: settle.restart() }
    }
    Timer {
        id: settle
        interval: 600
        onTriggered: root.refresh()
    }
}
