pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "lib/logic.js" as Logic

// Every shortcut Hyprland knows. Since its settings became Lua, it can only say
// what a shortcut does when it was given a description. For the others, your own
// files are searched for the line that sets it.
Singleton {
    id: root
    property var list: []       // [{ keys, does }]
    function load() { if (!reader.running) reader.running = true; }
    Process {
        id: reader
        command: ["sh", "-c", 'hyprctl binds; echo "=====FILES"; d=${XDG_CONFIG_HOME:-$HOME/.config}/hypr; find -L "$d" -maxdepth 4 -name "*.lua" -size -200k -exec cat {} + 2>/dev/null']
        stdout: StdioCollector {
            onStreamFinished: {
                const [binds, files] = text.split("=====FILES\n");
                root.list = Logic.shortcuts(binds, files ?? "");
            }
        }
    }
}
