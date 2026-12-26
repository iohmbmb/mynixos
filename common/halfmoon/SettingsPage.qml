import QtQuick
import "lib/settings.js" as Check

// How halfmoon looks, and what it needs to know about your system.
Item {
    id: win

    readonly property var groups: [
        { name: "Look", rows: [
            { title: "Colours", kind: "pick", choices: [["", "From the wallpaper"]].concat(Theme.names.map(n => [n, n, Theme.palettes[n].accent])),
                get: () => Settings.match ? "" : Settings.palette,
                set: v => {
                    if (v !== "")
                        Settings.palette = v;
                    Settings.match = v === "";
                } },
            Config.row("textScale", "Text size", "", "pick", { choices: [[0.9, "Small"], [1, "Medium"], [1.1, "Usual"], [1.2, "Large"]] }),
            { title: "Font", kind: "font", key: "font" },
            { title: "Font for numbers", kind: "font", key: "mono" },
            { title: "Night light", note: "Warmer colours for the evening", kind: "switch", get: () => Settings.nightLight, set: v => Settings.nightLight = v },
            { title: "How warm", kind: "level", show: () => Settings.nightLight, get: () => Settings.warmth, set: v => Settings.warmth = v },
            Config.row("hotEdge", "Bottom edge opens the launcher", "Touch the bottom of the screen with the mouse", "switch")
        ] },
        { name: "System", rows: [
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
                        Loader {
                            id: slot
                            required property var modelData
                            width: group.width
                            height: item ? item.implicitHeight : 0
                            visible: modelData.show ? modelData.show() : true
                            sourceComponent: modelData.kind === "font" ? fontRow : plainRow
                            Component { id: fontRow; FontPick { width: slot.width; title: slot.modelData.title; key: slot.modelData.key } }
                            Component { id: plainRow; SettingRow { width: slot.width; row: slot.modelData } }
                        }
                    }
                }
            }
            Label { width: parent.width; topPadding: 6; wrapMode: Text.WordWrap; font.pixelSize: Theme.px(13); color: Theme.dim; text: "These count for this computer only. They win over config.json, and Undo goes back to it." }
        }
    }
}
