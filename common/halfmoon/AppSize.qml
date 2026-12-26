pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Services.UPower
import "lib/logic.js" as Logic

// The size halfmoon's apps open in: the same as a new kitty window. Whenever a
// floating one opens, its real size is taken. Until then it is worked out from
// kitty's settings. An app that needs more room opens at the smallest size it can use.
Singleton {
    id: root

    readonly property bool laptop: UPower.displayDevice?.isLaptopBattery ?? false
    readonly property var kitty: Logic.kittySize(reader.said, laptop ? [60, 16] : [78, 23])
    readonly property real dots: Quickshell.screens.find(s => s.name === Ui.focusedScreen())?.devicePixelRatio ?? 1
    // kitty's letters fill whole dots of the screen.
    function whole(size) { return Math.ceil(size * dots - 0.1) / dots; }
    readonly property real em: kitty.points * 96 / 72 / 100
    readonly property int width: Settings.appSize[0] || kitty.pixels[0] || Math.round(kitty.cells[0] * whole(letter.advanceWidth("0") * em) + 2 * kitty.edge * 96 / 72)
    readonly property int height: Settings.appSize[1] || kitty.pixels[1] || Math.round(kitty.cells[1] * whole(letter.height * em) + 2 * kitty.edge * 96 / 72)

    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event.name !== "openwindow")
                return;
            const [address, , kind] = event.data.split(",");
            if (kind.toLowerCase() !== "kitty")
                return;
            settled.address = address;
            settled.restart();
        }
    }
    // Once it has its place, and before you resize it.
    Timer {
        id: settled
        property string address: ""
        interval: 300
        onTriggered: if (!looker.running) looker.running = true
    }
    Process {
        id: looker
        command: ["hyprctl", "-j", "clients"]
        stdout: StdioCollector {
            onStreamFinished: {
                const size = Logic.openedSize(text, settled.address);
                if (size && size.join() !== Settings.appSize.join())
                    Settings.appSize = size;
            }
        }
    }
    FontMetrics {
        id: letter
        font.family: root.kitty.font
        font.pixelSize: 100
    }
    Process {
        id: reader
        property string said: ""
        running: true
        command: ["bash", Quickshell.shellPath("scripts/kitty.sh")]
        stdout: StdioCollector { onStreamFinished: reader.said = text }
    }
}
