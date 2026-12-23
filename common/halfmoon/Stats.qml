pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    property real cpu: 0
    property real cpuTemp: 0
    property real memoryUsed: 0      // GB
    property real memoryTotal: 1
    property bool hasGpu: false
    property real gpu: 0
    property real vramUsed: 0        // GB
    property real vramTotal: 1
    property real gpuTemp: 0
    property real down: 0            // MB/s
    property real up: 0
    property string address: ""
    property string generation: ""
    property real built: 0

    // The last minute of each, newest last.
    property var history: ({ cpu: [], gpu: [], vram: [], ram: [], down: [] })
    property var last: ({})

    function read(text) {
        const now = Date.now();
        const got = {};
        for (const line of text.trim().split("\n")) {
            const f = line.split(" ");
            got[f[0]] = f.slice(1);
        }
        const n = k => (got[k] ?? []).map(Number);
        if (got.cpu) {
            const [total, idle] = n("cpu");
            if (last.total !== undefined && total > last.total)
                cpu = 1 - (idle - last.idle) / (total - last.total);
            last.total = total;
            last.idle = idle;
        }
        if (got.mem) {
            memoryTotal = n("mem")[0] / 1048576;
            memoryUsed = (n("mem")[0] - n("mem")[1]) / 1048576;
        }
        if (got.ctemp)
            cpuTemp = n("ctemp")[0] / 1000;
        hasGpu = !!got.gpu;
        if (got.gpu) {
            const g = n("gpu");
            gpu = g[0] / 100;
            vramUsed = g[1] / 1024;
            vramTotal = Math.max(0.1, g[2] / 1024);
            gpuTemp = g[3];
        }
        if (got.net) {
            const [rx, tx] = n("net");
            const seconds = (now - (last.time ?? now)) / 1000;
            if (last.rx !== undefined && seconds > 0 && rx >= last.rx) {
                down = (rx - last.rx) / seconds / 1e6;
                up = Math.max(0, tx - last.tx) / seconds / 1e6;
            }
            last.rx = rx;
            last.tx = tx;
        }
        last.time = now;
        address = got.ip ? got.ip[0] : "";
        if (got.nixos) {
            generation = got.nixos[0];
            built = Number(got.nixos[1]) * 1000;
        }
        const add = (k, v) => history[k].concat([v]).slice(-30);
        history = {
            cpu: add("cpu", cpu),
            gpu: add("gpu", gpu),
            vram: add("vram", vramUsed / vramTotal),
            ram: add("ram", memoryUsed / memoryTotal),
            down: add("down", down)
        };
    }

    Process {
        id: reader
        running: true
        command: ["sh", Quickshell.shellPath("scripts/stats.sh")]
        stdout: StdioCollector { onStreamFinished: root.read(text) }
    }
    Timer {
        interval: 2000
        running: true
        repeat: true
        onTriggered: reader.running = true
    }
}
