import QtQuick
import Quickshell
import Quickshell.Hyprland
import "lib/logic.js" as Logic
import "lib/emoji.js" as Emoji

Item {
    id: root
    property bool open: false
    property bool live: open      // stays true while the drawer slides away
    property string mode: "Apps"
    property int at: 0
    readonly property int shownRows: 8

    width: 660
    implicitHeight: 14 + Math.max(1, Math.min(shownRows, results.length)) * 48 + 52 + 54 + 14

    onOpenChanged: {
        if (!open)
            return;
        mode = Ui.launcherMode || "Apps";
        Ui.launcherMode = "";
        field.text = "";
        at = 0;
        field.forceActiveFocus();
    }

    readonly property string query: field.text

    readonly property var modes: ["Apps", "Windows", "Commands", "Emoji", "Keys", "Power"]
    onModeChanged: if (mode === "Keys") Shortcuts.load()

    readonly property var own: [
        { name: "Calendar", note: "Shell app", icon: "cal", run: () => Ui.calendarWindow = true },
        { name: "Monitor", note: "Shell app", icon: "chip", run: () => Ui.monitorWindow = true },
        { name: "Mixer", note: "Shell app", icon: "sound", run: () => Ui.mixerWindow = true },
        { name: "Network", note: "Shell app", icon: "wifi", run: () => Ui.networkWindow = true },
        { name: "Files", note: "Shell app", icon: "file", run: () => Ui.filesWindow = true },
        { name: "Shortcuts", note: "Keyboard and touch", icon: "keys", extra: "gestures touch tablet keyboard keys binds", run: () => Ui.command = "shortcuts" },
        { name: "Quick question", note: "Ask " + Persona.name, icon: "spark", extra: "assistant ai ask routine", run: () => Ui.quick = true },
        { name: "Settings", note: "Look and system", icon: "gear", extra: "options preferences config reglages parametres", run: () => Ui.command = "settings" },
        { name: "Command Center", note: "Settings, phone, screens and more", icon: "grid", extra: "control centre settings reglages", run: () => Ui.command = "settings" },
        { name: "Sleep and lock", note: "Command Center", icon: "moon", extra: "awake screen suspend veille", run: () => Ui.command = "sleep" },
        { name: "System", note: "Updates and versions", icon: "flake", extra: "nixos update upgrade generation rollback clean mise a jour", run: () => Ui.command = "system" },
        { name: "Screens", note: "Command Center", icon: "screen", extra: "monitor display resolution scale ecran", run: () => Ui.command = "screens" },
        { name: "Phone", note: "Command Center", icon: "phone", extra: "kde connect android telephone", run: () => Ui.command = "phone" },
        { name: "The den", note: Focus.on ? Focus.brief : "Focus, with " + Pal.name, icon: "focus", extra: "focus pomodoro timer concentration taniere nival mascot walk snowball home", run: () => Ui.denWindow = true },
        { name: "News", note: News.left > 0 ? News.left + " left to read" : "Your daily paper", icon: "news", extra: "paper newspaper journal actualites info", run: () => News.open() },
        { name: "Print", note: "Command Center", icon: "print", extra: "printer imprimer imprimante", run: () => Ui.command = "print" },
        { name: Persona.name, note: "Your assistant", extra: "assistant ai", icon: "spark", run: () => { Ui.assistantScreen = Ui.screen; Ui.assistant = true; } },
        { name: "All windows", note: "Overview", icon: "grid", extra: "workspaces overview", run: () => Ui.toggleOverview(Ui.screen || Ui.focusedScreen()) },
        { name: "Wallpaper", note: "Change the look", icon: "image", stay: true, run: () => Ui.panel = "wallpaper" }
    ]
    readonly property var pool: {
        if (mode === "Apps")
            return own.concat(DesktopEntries.applications.values.filter(e => !e.noDisplay)
                .sort((a, b) => a.name.localeCompare(b.name)).map(e => ({
                name: e.name, note: e.genericName, extra: e.genericName + " " + e.comment + " " + e.keywords.join(" "),
                image: e.icon, icon: "grid", run: () => Tools.launch(e)
            })));
        if (mode === "Windows")
            return Hyprland.toplevels.values.map(w => ({
                name: w.title, note: "Workspace " + (w.workspace?.name ?? "?"), extra: w.wayland?.appId ?? "",
                image: w.wayland?.appId ?? "", icon: "win", run: () => w.wayland?.activate()
            }));
        if (mode === "Commands")
            return [
                { name: "Change the wallpaper", note: "Previews as you browse", icon: "image", stay: true, run: () => Ui.panel = "wallpaper" },
                { name: "Rebuild NixOS", note: Versions.command, icon: "flake", run: () => Tools.rebuild() },
                { name: "Unload the AI model", note: "Frees the GPU", icon: "chip", run: () => Ollama.unload() },
                { name: "Ask about the screen", note: "Select an area", icon: "spark", run: () => Ollama.explainScreen("") },
                { name: "Take a screenshot", note: "Select an area", icon: "screen", run: () => root.shell("sleep 0.5; slurp | grim -g - - | wl-copy") },
                { name: "Pick a colour", note: "From the screen", icon: "light", run: () => root.shell("sleep 0.5; hyprpicker -a") },
                { name: Settings.silent ? "Allow notifications" : "Silence notifications", note: "", icon: "mute", run: () => Settings.silent = !Settings.silent },
                { name: "Practise the lock screen", note: "Opens by itself in 30 s", icon: "unlock", run: () => Ui.practiceRequested() }
            ];
        if (mode === "Emoji")
            return Emoji.all().map(e => ({ name: e.name, note: "Copy", extra: e.extra, glyph: e.emoji, icon: "", run: () => Tools.copy(e.emoji) }));
        if (mode === "Keys")
            return Shortcuts.list.map(k => ({ name: k.does, note: k.keys, extra: k.keys, icon: "key", run: () => {} }));
        return [
            { name: "Lock", note: "", icon: "lock", run: () => Tools.power("lock") },
            { name: "Log out", note: "", icon: "out", run: () => Tools.power("logout") },
            { name: "Restart", note: "", icon: "restart", run: () => Tools.power("reboot") },
            { name: "Shut down", note: "", icon: "power", run: () => Tools.power("poweroff") }
        ];
    }
    function shell(command) { Quickshell.execDetached(["sh", "-c", command]); }

    readonly property var results: {
        if (!live)
            return [];
        if (Logic.isSum(query)) {
            const answer = Logic.sum(query);
            if (answer !== "")
                return [{ name: answer, note: "Copy result", icon: "calc", run: () => Tools.copy(answer) }];
        }
        const timer = mode === "Apps" && query.match(/^(?:timer|remind|minuteur|rappel)\s+(\d+(?:[.,]\d+)?)\s*(h|m|min|minutes?|heures?|hours?)?\s*(.*)$/i);
        if (timer) {
            const m = Number(timer[1].replace(",", ".")) * (/^h/i.test(timer[2] ?? "") ? 60 : 1);
            if (m > 0 && m <= 10080)
                return [{ name: timer[3] || "Timer", note: "In " + (m >= 60 ? Math.floor(m / 60) + " h " + Math.round(m % 60) + " min" : m + " min"), icon: "bell", run: () => Reminders.set(m, timer[3]) }];
        }
        return pool.map((r, i) => ({ r: r, i: i, s: Logic.score(r.name, r.extra ?? r.note, query) }))
            .filter(x => x.s > 0).sort((a, b) => (b.s - a.s) || (a.i - b.i)).map(x => x.r);
    }
    onResultsChanged: at = 0

    function run(item) {
        if (!item)
            return;
        if (!item.stay)
            Ui.close();
        item.run();
    }
    function step(by) {
        if (results.length === 0)
            return;
        at = (at + by + results.length) % results.length;
        list.positionViewAtIndex(at, ListView.Contain);
    }
    function setMode(name) {
        mode = name;
        at = 0;
        field.forceActiveFocus();
    }

    Item {
        id: area
        x: 14
        y: 14
        width: parent.width - 28
        height: Math.min(root.shownRows, root.results.length) * 48
        // Picks the row under the mouse, but only when the mouse itself moves,
        // so the arrow keys keep their place while the list slides by.
        property point last: Qt.point(-1, -1)
        function pick() {
            const i = list.indexAt(10, mouse.point.position.y + list.contentY);
            if (i >= 0)
                root.at = i;
        }
        HoverHandler {
            id: mouse
            onPointChanged: {
                const p = point.position;
                if (!hovered || (p.x === area.last.x && p.y === area.last.y))
                    return;
                const first = area.last.x < 0;
                area.last = Qt.point(p.x, p.y);
                if (!first)
                    area.pick();
            }
        }
        Rectangle {
            visible: list.contentHeight > list.height + 1
            z: 1
            x: parent.width + 5
            y: list.contentY / Math.max(1, list.contentHeight) * list.height
            width: 4
            height: Math.max(24, list.height * list.height / Math.max(1, list.contentHeight))
            radius: 2
            color: Theme.off
        }
        ListView {
            id: list
            anchors.fill: parent
            clip: true
            onMovementEnded: if (mouse.hovered) area.pick()
            model: root.results
            boundsBehavior: Flickable.StopAtBounds

            delegate: Press {
                id: row
                required property var modelData
                required property int index
                readonly property string picture: modelData.image ? Quickshell.iconPath(modelData.image, true) : ""
                width: list.width
                height: 48
                radius: 12
                active: index === root.at
                onClicked: root.run(modelData)

                Rectangle {
                    x: 8
                    y: 7
                    width: 34
                    height: 34
                    radius: 9
                    visible: row.picture === ""
                    color: row.active ? Qt.alpha("#000000", 0.12) : Theme.raised
                    Icon {
                        anchors.centerIn: parent
                        name: row.modelData.icon
                        color: row.ink
                    }
                    Text {
                        anchors.centerIn: parent
                        visible: text !== ""
                        text: row.modelData.glyph ?? ""
                        font.pixelSize: 21
                    }
                }
                Image {
                    x: 9
                    y: 8
                    width: 32
                    height: 32
                    visible: row.picture !== ""
                    source: row.picture
                    sourceSize.width: 64
                    sourceSize.height: 64
                    asynchronous: true
                }
                Label {
                    x: 54
                    width: parent.width - x - note.width - 28
                    anchors.verticalCenter: parent.verticalCenter
                    text: row.modelData.name
                    font.pixelSize: Theme.px(15)
                    font.weight: Font.DemiBold
                    color: row.ink
                    elide: Text.ElideRight
                    maximumLineCount: 1
                }
                Label {
                    id: note
                    anchors.right: parent.right
                    anchors.rightMargin: 14
                    anchors.verticalCenter: parent.verticalCenter
                    width: Math.min(implicitWidth, 260)
                    text: row.modelData.note ?? ""
                    font.pixelSize: Theme.px(13)
                    color: row.active ? Theme.ink : Theme.dim
                    elide: Text.ElideRight
                }
            }
        }
    }
    Label {
        x: 28
        y: 14
        height: 48
        visible: root.results.length === 0
        text: "No match. Try another word, or type a sum."
        color: Theme.dim
    }

    Row {
        x: 16
        y: root.implicitHeight - 14 - 54 - 42
        spacing: 6
        Repeater {
            model: root.modes
            TextButton {
                required property string modelData
                height: 32
                size: 13
                text: modelData
                idle: root.mode === modelData ? Theme.raised : "transparent"
                onClicked: root.setMode(modelData)
            }
        }
    }
    Rectangle {
        x: 14
        y: root.implicitHeight - 14 - 54
        width: parent.width - 28
        height: 54
        radius: 16
        color: Theme.deep
        Icon {
            x: 18
            anchors.verticalCenter: parent.verticalCenter
            name: "search"
            size: 19
        }
        Field {
            id: field
            x: 50
            width: parent.width - 68
            height: parent.height
            font.pixelSize: Theme.px(17)
            hint: ({
                Apps: "Open an app, type a sum, : for emoji, > for commands",
                Windows: "Jump to a window",
                Commands: "Run a command",
                Emoji: "Search an emoji, Enter copies it",
                Keys: "Search your shortcuts",
                Power: "Lock, log out, restart"
            })[root.mode]
            onTextEdited: {
                if (text.startsWith(">")) {
                    root.mode = "Commands";
                    text = text.slice(1).trimStart();
                } else if (text.startsWith(":")) {
                    root.mode = "Emoji";
                    text = text.slice(1).trimStart();
                }
            }
            onAccepted: root.run(root.results[root.at])
            Keys.onPressed: event => {
                const modes = root.modes;
                if (event.key === Qt.Key_Down)
                    root.step(1);
                else if (event.key === Qt.Key_Up)
                    root.step(-1);
                else if (event.key === Qt.Key_Tab)
                    root.setMode(modes[(modes.indexOf(root.mode) + 1) % modes.length]);
                else if (event.key === Qt.Key_Escape)
                    Ui.close();
                else
                    return;
                event.accepted = true;
            }
        }
    }
}
