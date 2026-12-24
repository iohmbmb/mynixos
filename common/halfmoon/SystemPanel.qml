import QtQuick

Column {
    id: root
    width: 388
    spacing: 8

    function gb(v) { return v.toFixed(1) + " GB"; }
    function minutes(until) {
        const m = Math.round((until - Date.now()) / 60000);
        return m > 600 ? "stays loaded" : "unloads in " + Math.max(1, m) + " min";
    }

    Row {
        anchors.horizontalCenter: parent.horizontalCenter
        spacing: Stats.hasGpu ? 6 : 60
        Gauge {
            text: "CPU"
            value: Stats.cpu
            note: Stats.cpuTemp > 0 ? Math.round(Stats.cpuTemp) + "°C" : ""
        }
        Gauge {
            visible: Stats.hasGpu
            text: "GPU"
            value: Stats.gpu
            note: Math.round(Stats.gpuTemp) + "°C"
        }
        Gauge {
            visible: Stats.hasGpu
            text: "VRAM"
            value: Stats.vramUsed / Stats.vramTotal
            note: root.gb(Stats.vramUsed)
        }
        Gauge {
            text: "RAM"
            value: Stats.memoryUsed / Stats.memoryTotal
            note: root.gb(Stats.memoryUsed)
        }
    }
    Card {
        width: parent.width
        icon: "chip"
        title: Ollama.status
        note: Ollama.loaded ? root.gb(Ollama.loaded.gb) + (Ollama.far ? " on your other computer, " : Ollama.loaded.slow ? " on the processor, " : " on the GPU, ") + root.minutes(Ollama.loaded.until) : Ollama.reachable ? "No model in memory" : Ollama.base
        button: Ollama.loaded ? "Unload" : Ollama.reachable && Ollama.own !== "" ? "Load" : ""
        onPressed: Ollama.loaded ? Ollama.unload() : Ollama.load()
    }
    Card {
        visible: Stats.generation !== ""
        width: parent.width
        icon: "flake"
        title: "NixOS generation " + Stats.generation
        note: "Built " + new Date(Stats.built).toLocaleDateString(Qt.locale("en_GB"), "d MMMM yyyy")
        button: "Open"
        onPressed: {
            Ui.close();
            Ui.systemWindow = true;
        }
    }
    TextButton {
        width: parent.width
        text: "Open Monitor"
        onClicked: {
            Ui.close();
            Ui.monitorWindow = true;
        }
    }
}
