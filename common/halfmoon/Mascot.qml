import QtQuick
import Quickshell
import "lib/nival.js" as Nival

// The assistant's mascot. The drawings are in lib/nival.js.
Item {
    id: root

    property string pose: "full"           // full, or sit on an answer
    property real size: 58                 // about how wide
    property string mood: Ollama.mood      // ready, think, happy, ask or sleep

    // Every cell covers whole pixels of the screen, or the edges would blur.
    readonly property int across: Nival.width(pose)
    readonly property real dots: QsWindow.window?.devicePixelRatio ?? 1
    readonly property real cell: {
        const near = Math.max(1, Math.round(size * dots / across));
        return (near > 1 && near * across / dots > size * 1.2 ? near - 1 : near) / dots;
    }
    width: cell * across
    height: cell * Nival.height(pose)

    readonly property var ice: ({ w: "#FFFFFF", l: "#E4F2F9", s: "#C4DFEC", b: "#A9D0E4", d: "#6E9DB6", k: "#1C3341", c: "#E6B7B4", f: Theme.dim, o: Theme.second, "!": Theme.warn })
    readonly property var own: ({ w: "#FFFFFF", l: Theme.text, s: Qt.tint(Theme.text, Qt.alpha(Theme.second, 0.45)), b: Theme.second, d: Qt.darker(Theme.second, 1.5), k: Theme.ink, c: Theme.warn, f: Theme.dim, o: Theme.second, "!": Theme.warn })
    readonly property var colours: Settings.mascot === "theme" ? own : ice

    property int beat: 0
    onMoodChanged: beat = 0
    Timer {
        running: root.visible
        interval: root.mood === "think" ? 350 : root.mood === "ready" ? 750 : root.mood === "sleep" ? 1000 : 550
        repeat: true
        onTriggered: root.beat++
    }
    Repeater {
        model: Nival.runs(root.pose, root.mood, root.beat)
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
