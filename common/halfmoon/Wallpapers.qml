pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    property var list: []
    property string preview: ""
    readonly property string saved: list.includes(Settings.wallpaper) ? Settings.wallpaper : list[0] ?? ""
    readonly property string current: preview !== "" ? preview : saved

    function title(path) {
        return path.split("/").pop().replace(/\.[^.]+$/, "").replace(/[_-]+/g, " ");
    }
    function step(by) {
        if (list.length === 0)
            return;
        const at = Math.max(0, list.indexOf(current));
        preview = list[(at + by + list.length) % list.length];
    }
    function keep() {
        if (preview !== "")
            Settings.wallpaper = preview;
        preview = "";
    }
    function refresh() { finder.running = true; }
    Connections {
        target: Config
        function onWallpaperFolderChanged() { root.refresh(); }
    }

    Process {
        id: finder
        running: true
        command: ["find", "-L", Config.wallpaperFolder, "-maxdepth", "3", "-type", "f", "(",
            "-iname", "*.jpg", "-o", "-iname", "*.jpeg", "-o", "-iname", "*.png", "-o", "-iname", "*.webp", ")"]
        stdout: StdioCollector {
            onStreamFinished: root.list = text.trim().split("\n").filter(l => l !== "").sort()
        }
    }
}
