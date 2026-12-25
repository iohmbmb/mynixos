pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "lib/colours.js" as Colours

// Gives the shell's colours to other programs, as small files in
// ~/.local/state/halfmoon/colours. Each program has to be told once to read its own.
Singleton {
    id: root

    readonly property string kitty: Colours.kitty(Theme.current)
    readonly property string nvim: Colours.nvim(Theme.current)
    onKittyChanged: settle.restart()
    onNvimChanged: settle.restart()
    Component.onCompleted: settle.restart()

    // Not while a wallpaper is still being looked at.
    Timer {
        id: settle
        interval: 1200
        onTriggered: {
            if (writer.running) {
                restart();
                return;
            }
            writer.command = ["sh", Quickshell.shellPath("scripts/colours.sh"), "kitty.conf", root.kitty, "nvim.json", root.nvim];
            writer.running = true;
        }
    }
    Process {
        id: writer
        stderr: StdioCollector { id: complaint }
        onExited: code => {
            if (code !== 0)
                console.warn("Colours for other programs were not written:", complaint.text);
        }
    }
}
