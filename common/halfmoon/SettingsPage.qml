import QtQuick
import "lib/settings.js" as Check

// Every setting in one place. Those with a page or window of their own are
// here too, as a button that takes you there.
Item {
    id: win

    readonly property var groups: ["Look", "Assistant", "Nival", "Time and place", "Screens", "Files and copies", "System"]
    property string group: "Look"

    // A setting that config.json holds too
    function own(group, key, title, note, kind, more) {
        return Object.assign({ group: group, title: title, note: note, kind: kind, keys: [key], get: () => Config[key], set: v => Config.change(key, v) }, more ?? {});
    }
    // One that only the shell holds
    function mine(group, key, title, note, kind, more) {
        return Object.assign({ group: group, title: title, note: note, kind: kind, get: () => Settings[key], set: v => Settings[key] = v }, more ?? {});
    }
    function go(group, title, note, run, more) {
        return Object.assign({ group: group, title: title, note: note, kind: "go", run: run }, more ?? {});
    }
    readonly property var rows: [
        go("Look", "Wallpaper", "", () => Ui.toggle("wallpaper", Ui.focusedScreen()), { button: "Choose", words: "picture background fond" }),
        { group: "Look", title: "Colours", note: "", words: "theme palette couleurs", kind: "pick",
            choices: [["", "From the wallpaper"]].concat(Theme.names.map(n => [n, n])),
            get: () => Settings.match ? "" : Settings.palette,
            set: v => {
                if (v !== "")
                    Settings.palette = v;
                Settings.match = v === "";
            } },
        own("Look", "textScale", "Text size", "", "pick", { choices: [[0.9, "Small"], [1, "Medium"], [1.1, "Usual"], [1.2, "Large"]], words: "font scale taille texte" }),
        own("Look", "font", "Font", "", "text", { check: t => Check.font(t, Qt.fontFamilies()), words: "police" }),
        own("Look", "mono", "Font for numbers", "", "text", { check: t => Check.font(t, Qt.fontFamilies()), words: "police mono clock" }),
        mine("Look", "nightLight", "Night light", "Warmer colours for the evening", "switch", { words: "blue lumiere nuit" }),
        mine("Look", "warmth", "How warm", "", "level", { words: "night light", show: () => Settings.nightLight }),
        own("Look", "hotEdge", "Bottom edge opens the launcher", "Touch the bottom of the screen with the mouse", "switch"),

        mine("Assistant", "botName", "Name", "", "text", { hint: "What do you call it?", check: t => ({ value: t.trim().slice(0, 24) }), words: "nom" }),
        { group: "Assistant", title: "How it talks", note: "", words: "personality style manner", kind: "pick", choices: Persona.styles.map(s => [s.id, s.name]), get: () => Persona.style.id, set: v => Settings.botStyle = v },
        { group: "Assistant", title: "Answers", note: "", words: "length short long", kind: "pick", choices: Persona.lengths.map(s => [s.id, s.name]), get: () => Persona.size.id, set: v => Settings.botLength = v },
        go("Assistant", "In your own words", "What else it should know about how to talk to you", () => Ui.openAssistant("manner"), { button: "Write" }),
        go("Assistant", "Model", "On this computer or in the cloud", () => Ui.openAssistant("models"), { button: "Choose", words: "ollama llm ai cloud think key" }),
        mine("Assistant", "skills", "Use its skills", "Off, it only talks, and starts faster", "switch", { words: "tools actions" }),
        mine("Assistant", "lean", "Only the skills a question needs", "Faster on a computer without a graphics card", "switch", { show: () => Settings.skills && Ollama.slow }),
        mine("Assistant", "preload", "Get ready when the panel opens", "Loads the model at once, so the first answer comes sooner", "switch", { words: "preload memory" }),
        mine("Assistant", "docked", "Keep windows beside the panel", "Instead of under it", "switch", { words: "dock pin" }),
        go("Assistant", "Folders it may use", "You choose where it may read and write, and where never", () => Ui.openAssistant("folders"), { words: "files write read permission dossiers" }),
        go("Assistant", "What it remembers", "", () => Ui.openAssistant("memory"), { words: "memory" }),
        go("Assistant", "Routines", "", () => Ui.openAssistant("routines")),
        { group: "Assistant", title: "Translate to", note: "", words: "language langue", kind: "text", keys: ["languages"], check: Check.line, get: () => Config.languages[0] ?? "English", set: v => Config.change("languages", [v, Config.languages[1] ?? "French"]) },
        { group: "Assistant", title: "And from that language to", note: "", words: "translate langue", kind: "text", keys: ["languages"], check: Check.line, get: () => Config.languages[1] ?? "French", set: v => Config.change("languages", [Config.languages[0] ?? "English", v]) },
        own("Assistant", "context", "How much of a chat it keeps in mind", "More uses more memory on the graphics card, and is slower", "pick", { choices: [[4096, "Little"], [8192, "Normal"], [16384, "Much"], [32768, "Very much"]], words: "context tokens" }),
        own("Assistant", "ollamaUrl", "Address of Ollama", "", "text", { check: t => Check.address(t, false), words: "server url" }),
        own("Assistant", "ollamaFar", "Ollama on another computer", "Used whenever it answers. Leave it empty to stay on this one", "text", { hint: "http://192.168.1.20:11434", check: t => Check.address(t, true), words: "server url remote" }),
        own("Assistant", "searchUrl", "Address of the search engine", "A SearXNG of yours. halfmoon.nix starts one", "text", { check: t => Check.address(t, false), words: "web searxng url" }),

        mine("Nival", "mascot", "Colours", "", "pick", { choices: [["ice", "Ice"], ["theme", "Your colours"], ["none", "Hidden"]], words: "mascot hide" }),
        mine("Nival", "dress", "Dress for the season", "", "switch", { show: () => Pal.there, words: "clothes" }),
        mine("Nival", "strolls", "Walks on your desktop", "", "pick", { choices: [["never", "Never"], ["some", "Now and then"], ["often", "Often"]], show: () => Pal.there }),
        mine("Nival", "naps", "Nap on a window while you are away", "", "switch", { show: () => Pal.walks }),
        go("Nival", "Its den", "", () => Ui.command = "den", { show: () => Pal.there }),

        { group: "Time and place", title: "Where you are", note: "For the weather. A town, or coordinates. The search asks Open-Meteo, which also sends the weather", words: "town city latitude longitude location ville meteo", kind: "town", keys: ["latitude", "longitude"],
            get: () => (Settings.config.town ?? "") !== "" ? Settings.config.town : Config.latitude + ", " + Config.longitude },
        own("Time and place", "clock24", "24-hour clock", "", "switch", { words: "time heure" }),
        own("Time and place", "holidays", "Public holidays", "", "pick", { choices: [["FR", "France"], ["FR-ALSACE", "Alsace"], ["BE", "Belgium"], ["LU", "Luxembourg"], ["DE", "Germany"], ["", "None"]], words: "calendar jours feries" }),
        own("Time and place", "remindBefore", "Remind me before an event", "", "pick", { choices: [[0, "Never"], [5, "5 min"], [10, "10 min"], [15, "15 min"], [30, "30 min"], [60, "1 h"]], words: "calendar notification rappel" }),
        go("Time and place", "Calendars", "Connect one, or share with your other computer", () => Ui.calendarWindow = true, { words: "ics google sync agenda" }),
        go("Time and place", "Focus times", "", () => Ui.command = "focus", { words: "pomodoro break work" }),

        go("Screens", "Resolution, size and place", "Also which screen is the main one", () => Ui.command = "screens", { words: "monitor display ecran scale" }),
        go("Screens", "Sleep and lock", "", () => Ui.command = "sleep", { words: "lid awake battery veille" }),
        own("Screens", "workspacesPerScreen", "Workspaces per screen", "With one screen you get twice as many. Change the workspace rules in your Hyprland settings to match", "pick", { choices: [2, 3, 4, 5].map(n => [n, String(n)]) }),
        go("Screens", "Keys and touch gestures", "", () => Ui.command = "shortcuts", { words: "shortcuts keyboard tablet clavier" }),

        own("Files and copies", "wallpapers", "Folder of wallpapers", "", "text", { check: t => Check.folder(t, false), words: "pictures dossier" }),
        { group: "Files and copies", title: "Show files as", note: "", words: "list tiles", kind: "pick", choices: [[false, "Tiles"], [true, "A list"]], get: () => Settings.filesList, set: v => Settings.filesList = v },
        mine("Files and copies", "filesHidden", "Show hidden files", "", "switch"),
        { group: "Files and copies", title: "Never keep what I copy from", note: "Names of apps, with commas between them. Their copies stay out of the clipboard history", words: "clipboard password private keepassxc", kind: "text", keys: ["privateApps"], check: Check.names, get: () => Config.privateApps.join(", "), set: v => Config.change("privateApps", v) },
        own("Files and copies", "sharedFolder", "Folder of your events", "Empty for the usual one. What is in the old folder is not moved", "text", { hint: "~/.local/share/halfmoon/shared", check: t => Check.folder(t, true), words: "calendar sync memory" }),

        mine("System", "silent", "Silent", "Notifications wait in the control centre", "switch", { words: "notifications mute do not disturb" }),
        own("System", "passwordPrompts", "Ask for admin passwords in this style", "Off, another program has to do it", "switch", { words: "polkit" }),
        own("System", "terminal", "Terminal", "", "text", { check: Check.program, words: "kitty console" }),
        own("System", "flake", "Folder of your NixOS configuration", "Empty: found by itself", "text", { hint: "~/.config/nixos", check: t => Check.folder(t, true), words: "flake" }),
        own("System", "rebuild", "Command that rebuilds", "If you use an alias, write what it stands for", "text", { check: Check.line, words: "nixos update" }),
        go("System", "Updates and versions", "", () => Ui.command = "system", { words: "nixos generation" }),
        go("System", "Phone", "", () => Ui.command = "phone", { words: "kde connect" }),
        go("System", "Printers", "", () => Ui.command = "print")
    ]
    readonly property bool searching: search.text.trim() !== ""
    readonly property var found: searching ? rows.filter(r => Check.fits(r, search.text)) : rows.filter(r => r.group === group)
    onGroupChanged: list.contentY = 0
    onSearchingChanged: list.contentY = 0

    Heading { x: 24; y: 14; height: 40; text: "Settings" }
    Rectangle {
        x: 22
        y: 60
        width: parent.width - 44
        height: 46
        radius: 14
        color: Theme.deep
        Icon { x: 14; anchors.verticalCenter: parent.verticalCenter; name: "search"; size: 16 }
        Field { id: search; x: 42; width: parent.width - 56; height: parent.height; hint: "Search all settings" }
    }
    Flow {
        id: tabs
        x: 22
        y: 116
        width: parent.width - 44
        spacing: 8
        Repeater {
            model: win.groups
            TextButton {
                required property string modelData
                height: 38
                active: !win.searching && win.group === modelData
                text: modelData === "Nival" ? Pal.name : modelData
                onClicked: {
                    search.text = "";
                    win.group = modelData;
                }
            }
        }
    }
    Flickable {
        id: list
        x: 22
        y: tabs.y + tabs.implicitHeight + 12
        width: parent.width - 44
        height: parent.height - y
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        contentWidth: width
        contentHeight: page.implicitHeight + 24
        Column {
            id: page
            width: parent.width
            spacing: 8
            Label { visible: win.found.length === 0; height: 40; color: Theme.dim; text: "No setting by that name." }
            Repeater {
                model: win.found
                SettingRow {
                    required property var modelData
                    width: page.width
                    visible: modelData.show ? modelData.show() : true
                    row: modelData
                    tagged: win.searching
                }
            }
            Label { width: parent.width; topPadding: 6; wrapMode: Text.WordWrap; font.pixelSize: Theme.px(13); color: Theme.dim; text: "These count for this computer only. They win over config.json, and Undo goes back to it." }
        }
    }
}
