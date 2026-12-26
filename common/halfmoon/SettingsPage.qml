import QtQuick
import "lib/settings.js" as Check

// The settings that have no page or panel of their own.
Item {
    id: win

    readonly property var groups: [
        { name: "Look", rows: [
            { title: "Colours", kind: "pick", choices: [["", "From the wallpaper"]].concat(Theme.names.map(n => [n, n])),
                get: () => Settings.match ? "" : Settings.palette,
                set: v => {
                    if (v !== "")
                        Settings.palette = v;
                    Settings.match = v === "";
                } },
            Config.row("textScale", "Text size", "", "pick", { choices: [[0.9, "Small"], [1, "Medium"], [1.1, "Usual"], [1.2, "Large"]] }),
            Config.row("font", "Font", "", "text", { check: t => Check.font(t, Qt.fontFamilies()) }),
            Config.row("mono", "Font for numbers", "", "text", { check: t => Check.font(t, Qt.fontFamilies()) }),
            { title: "Night light", note: "Warmer colours for the evening", kind: "switch", get: () => Settings.nightLight, set: v => Settings.nightLight = v },
            { title: "How warm", kind: "level", show: () => Settings.nightLight, get: () => Settings.warmth, set: v => Settings.warmth = v },
            Config.row("hotEdge", "Bottom edge opens the launcher", "Touch the bottom of the screen with the mouse", "switch")
        ] },
        { name: "Time and place", rows: [
            { title: "Where you are", note: "For the weather. A town, or coordinates. The search asks Open-Meteo, which also sends the weather", kind: "town", keys: ["latitude", "longitude"],
                get: () => (Settings.config.town ?? "") !== "" ? Settings.config.town : Config.latitude + ", " + Config.longitude },
            Config.row("clock24", "24-hour clock", "", "switch"),
            Config.row("holidays", "Public holidays", "", "pick", { choices: [["FR", "France"], ["FR-ALSACE", "Alsace"], ["BE", "Belgium"], ["LU", "Luxembourg"], ["DE", "Germany"], ["", "None"]] }),
            Config.row("remindBefore", "Remind me before an event", "", "pick", { choices: [[0, "Never"], [5, "5 min"], [10, "10 min"], [15, "15 min"], [30, "30 min"], [60, "1 h"]] })
        ] },
        { name: "Files and copies", rows: [
            Config.row("wallpapers", "Folder of wallpapers", "", "text", { check: t => Check.folder(t, false) }),
            { title: "Show files as", kind: "pick", choices: [[false, "Tiles"], [true, "A list"]], get: () => Settings.filesList, set: v => Settings.filesList = v },
            { title: "Show hidden files", kind: "switch", get: () => Settings.filesHidden, set: v => Settings.filesHidden = v },
            { title: "Never keep what I copy from", note: "Names of apps, with commas between them. Their copies stay out of the clipboard history", kind: "text", keys: ["privateApps"], check: Check.names, get: () => Config.privateApps.join(", "), set: v => Config.change("privateApps", v) },
            Config.row("sharedFolder", "Folder of your events", "Empty for the usual one. What is in the old folder is not moved", "text", { hint: "~/.local/share/halfmoon/shared", check: t => Check.folder(t, true) })
        ] },
        { name: "System", rows: [
            Config.row("passwordPrompts", "Ask for admin passwords in this style", "Off, another program has to do it", "switch"),
            Config.row("terminal", "Terminal", "", "text", { check: Check.program }),
            Config.row("flake", "Folder of your NixOS configuration", "Empty: found by itself", "text", { hint: "~/.config/nixos", check: t => Check.folder(t, true) }),
            Config.row("rebuild", "Command that rebuilds", "If you use an alias, write what it stands for", "text", { check: Check.line })
        ] }
    ]

    Heading { x: 24; y: 14; height: 40; text: "Settings" }
    Flickable {
        x: 22
        y: 62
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
            Repeater {
                model: win.groups
                Column {
                    id: group
                    required property var modelData
                    width: page.width
                    spacing: 8
                    Heading { height: 34; verticalAlignment: Text.AlignBottom; text: group.modelData.name }
                    Repeater {
                        model: group.modelData.rows
                        SettingRow {
                            required property var modelData
                            width: group.width
                            row: modelData
                        }
                    }
                }
            }
            Label { width: parent.width; topPadding: 6; wrapMode: Text.WordWrap; font.pixelSize: Theme.px(13); color: Theme.dim; text: "These count for this computer only. They win over config.json, and Undo goes back to it." }
        }
    }
}
