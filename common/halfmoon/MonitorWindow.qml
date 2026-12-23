import QtQuick
import Quickshell
import Quickshell.Io
import "lib/logic.js" as Logic

FloatingWindow {
    id: win
    title: "Halfmoon Monitor"
    implicitWidth: 1040
    implicitHeight: 660
    minimumSize: Qt.size(760, 480)
    color: Theme.panel
    onVisibleChanged: if (!visible) Ui.monitorWindow = false
    onClosed: Ui.monitorWindow = false

    property var before: ({})
    property real beforeTime: 0
    property var rows: []
    property string sort: "cpu"
    property string asking: ""

    // Linux counts 100 ticks per second for each core.
    function read(text) {
        const now = Date.now();
        const all = Logic.processes(text);
        const seconds = (now - beforeTime) / 1000;
        rows = Object.values(all).map(p => ({
            name: p.name,
            pids: p.pids,
            memory: p.memory / 1073741824,
            cpu: beforeTime > 0 && before[p.name] ? Math.max(0, (p.ticks - before[p.name].ticks) / seconds / cores.count) : 0
        }));
        before = all;
        beforeTime = now;
    }
    readonly property var sorted: rows.slice().sort((a, b) => b[sort] - a[sort]).slice(0, 60)

    function end(row) {
        if (asking !== row.name) {
            asking = row.name;
            return;
        }
        asking = "";
        Quickshell.execDetached(["kill"].concat(row.pids.map(String)));
    }

    Process {
        id: cores
        property int count: 1
        running: true
        command: ["nproc"]
        stdout: StdioCollector { onStreamFinished: cores.count = Math.max(1, Number(text.trim())) }
    }
    Process {
        id: reader
        running: true
        command: ["sh", "-c", "cat /proc/[0-9]*/stat 2>/dev/null; true"]
        stdout: StdioCollector { onStreamFinished: win.read(text) }
    }
    Timer {
        interval: 2000
        running: true
        repeat: true
        onTriggered: reader.running = true
    }

    readonly property var charts: [
        { name: "CPU", key: "cpu", value: Stats.cpu, note: Stats.cpuTemp > 0 ? Math.round(Stats.cpuTemp) + "°C" : "" },
        { name: "GPU", key: "gpu", value: Stats.gpu, note: Math.round(Stats.gpuTemp) + "°C" },
        { name: "VRAM", key: "vram", value: Stats.vramUsed / Stats.vramTotal, note: "of " + Math.round(Stats.vramTotal) + " GB" },
        { name: "RAM", key: "ram", value: Stats.memoryUsed / Stats.memoryTotal, note: "of " + Math.round(Stats.memoryTotal) + " GB" }
    ].filter(c => Stats.hasGpu || (c.key !== "gpu" && c.key !== "vram"))

    Heading {
        x: 24
        y: 12
        height: 34
        text: "Monitor"
    }
    IconButton {
        anchors.right: parent.right
        anchors.rightMargin: 22
        y: 12
        icon: "x"
        iconSize: 15
        onClicked: Ui.monitorWindow = false
    }

    Row {
        id: tiles
        x: 22
        y: 56
        width: parent.width - 44
        spacing: 12
        Repeater {
            model: win.charts.length
            Rectangle {
                id: chart
                required property int index
                readonly property var info: win.charts[index]
                width: (tiles.width - 12 * (win.charts.length - 1)) / win.charts.length
                height: 132
                radius: 14
                clip: true
                color: Theme.deep
                Label { x: 16; y: 12; text: chart.info.name }
                Label { anchors.right: parent.right; anchors.rightMargin: 16; y: 12; mono: true; font.pixelSize: Theme.px(13); text: chart.info.note; color: Theme.dim }
                Label { x: 16; y: 34; mono: true; font.pixelSize: Theme.px(24); font.weight: Font.DemiBold; text: Math.round(chart.info.value * 100) + "%" }
                Graph {
                    y: 66
                    width: parent.width
                    height: 66
                    values: Stats.history[chart.info.key]
                    color: chart.info.value > 0.7 ? Theme.accent : Theme.second
                }
            }
        }
    }

    Item {
        id: header
        x: 22
        y: 200
        width: tiles.width
        height: 40
        Label { x: 12; anchors.verticalCenter: parent.verticalCenter; font.pixelSize: Theme.px(13); text: "Process"; color: Theme.dim }
        TextButton {
            x: parent.width - 330
            y: 4
            width: 100
            height: 32
            size: 13
            idle: win.sort === "cpu" ? Theme.raised : "transparent"
            text: "CPU"
            onClicked: win.sort = "cpu"
        }
        TextButton {
            x: parent.width - 220
            y: 4
            width: 110
            height: 32
            size: 13
            idle: win.sort === "memory" ? Theme.raised : "transparent"
            text: "Memory"
            onClicked: win.sort = "memory"
        }
    }
    ListView {
        x: 22
        y: 244
        width: tiles.width
        height: parent.height - y - 14
        clip: true
        // Rows are reused by position, so the list does not jump on every reading.
        model: win.sorted.length
        delegate: Item {
            id: row
            required property int index
            readonly property var info: win.sorted[index] ?? ({ name: "", cpu: 0, memory: 0, pids: [] })
            width: ListView.view.width
            height: 42
            Rectangle {
                anchors.fill: parent
                radius: 10
                color: hover.hovered ? Theme.raised : "transparent"
            }
            HoverHandler { id: hover }
            Label { x: 12; width: parent.width - 360; anchors.verticalCenter: parent.verticalCenter; font.weight: Font.DemiBold; text: row.info.name; elide: Text.ElideRight }
            Label { x: parent.width - 330; width: 86; anchors.verticalCenter: parent.verticalCenter; horizontalAlignment: Text.AlignRight; mono: true; text: row.info.cpu.toFixed(1) + "%" }
            Label { x: parent.width - 220; width: 96; anchors.verticalCenter: parent.verticalCenter; horizontalAlignment: Text.AlignRight; mono: true; text: row.info.memory.toFixed(1) + " GB" }
            TextButton {
                anchors.right: parent.right
                anchors.rightMargin: 4
                anchors.verticalCenter: parent.verticalCenter
                height: 32
                size: 13
                idle: "transparent"
                active: win.asking !== "" && win.asking === row.info.name
                text: active ? "Sure?" : "End"
                onClicked: win.end(row.info)
            }
        }
    }
    Timer {
        running: win.asking !== ""
        interval: 4000
        onTriggered: win.asking = ""
    }
}
