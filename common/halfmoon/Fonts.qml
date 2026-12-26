pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// The fonts of this computer, and which of them give every letter the same width.
Singleton {
    id: root
    property var even: []
    readonly property var all: Array.from(Qt.fontFamilies()).filter((f, i, l) => f !== "" && !f.startsWith(".") && l.indexOf(f) === i).sort((a, b) => a.localeCompare(b))
    readonly property var mono: all.filter(f => even.includes(f) || /\b(mono|code|courier|console|terminal)\b|mono$/i.test(f))
    function look() { if (even.length === 0) reader.running = true; }
    Process {
        id: reader
        command: ["fc-list", ":spacing=100", "family"]
        stdout: StdioCollector { onStreamFinished: root.even = text.split("\n").map(l => l.split(",")[0].replace(/\\/g, "").trim()).filter(f => f !== "") }
    }
}
