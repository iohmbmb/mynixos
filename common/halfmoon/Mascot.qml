import QtQuick
import Quickshell
import "lib/logic.js" as Logic

// The assistant's mascot, a pixel snowflake. The drawing is in lib/logic.js.
Item {
    id: root

    property real size: 50
    property string mood: Ollama.mood      // ready, think, happy, ask or sleep
    property bool still: false             // on the bar it only moves when something happens

    // Every cell covers whole pixels of the screen, or the edges would blur.
    readonly property real dots: QsWindow.window?.devicePixelRatio ?? 1
    readonly property real cell: {
        const near = Math.max(1, Math.round(size * dots / 25));
        return (near > 1 && near * 25 / dots > size * 1.25 ? near - 1 : near) / dots;
    }
    width: cell * 25
    height: width

    readonly property var ice: ({ light: "#E4F2F9", shade: "#C4DFEC", body: "#A9D0E4", dark: "#6E9DB6", shine: "#FFFFFF", ink: "#1C3341", cheek: "#E6B7B4", faint: Theme.dim, warn: Theme.warn })
    readonly property var own: ({ light: Theme.text, shade: Qt.tint(Theme.text, Qt.alpha(Theme.second, 0.45)), body: Theme.second, dark: Qt.darker(Theme.second, 1.5), shine: "#FFFFFF", ink: Theme.ink, cheek: Theme.warn, faint: Theme.dim, warn: Theme.warn })
    readonly property var colours: Settings.mascot === "theme" ? own : ice

    property int beat: 0
    onMoodChanged: beat = 0
    Timer {
        running: root.visible && (!root.still || ["think", "ask", "happy"].includes(root.mood))
        interval: root.mood === "think" ? 340 : 640
        repeat: true
        onTriggered: root.beat++
    }
    Item {
        // A small hop, one cell at a time
        y: !root.still && (root.mood === "ready" || root.mood === "happy") && root.beat % 2 === 1 ? root.cell : 0
        Repeater {
            model: Logic.flake(root.mood, root.beat % 2, root.beat % 8 === 6)
            Rectangle {
                required property var modelData
                x: modelData.x * root.cell
                y: modelData.y * root.cell
                width: modelData.w * root.cell
                height: root.cell
                antialiasing: false
                color: root.colours[modelData.c]
            }
        }
    }
}
