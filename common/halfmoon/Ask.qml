import QtQuick
import Quickshell.Io
import "lib/logic.js" as Logic

// Runs nmcli once and hands back its lines, split into fields.
Process {
    id: ask
    signal done(var rows)
    running: true
    environment: ({ LC_ALL: "C" })
    stdout: StdioCollector {
        onStreamFinished: ask.done(text.trim().split("\n").filter(l => l !== "").map(l => Logic.fields(l)))
    }
}
