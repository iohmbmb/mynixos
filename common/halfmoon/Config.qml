pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Your settings live in ~/.config/halfmoon/config.json. Every key is optional,
// so each computer can have its own file and share the rest of the shell.
// What you change on the Settings page wins over that file, which stays as it is.
Singleton {
    id: root

    readonly property var mine: Settings.config
    function isMine(key) { return mine[key] !== undefined; }
    function change(key, value) {
        if (JSON.stringify(file[key]) === JSON.stringify(value))
            forget([key]);
        else
            Settings.config = Object.assign({}, mine, { [key]: value });
    }
    // One of them as a line for SettingRow.qml
    function row(key, title, note, kind, more) {
        return Object.assign({ title: title, note: note, kind: kind, keys: [key], get: () => root[key], set: v => change(key, v) }, more ?? {});
    }
    function forget(keys) {
        const left = Object.assign({}, mine);
        for (const key of keys)
            delete left[key];
        Settings.config = left;
    }

    property alias mainScreen: file.mainScreen
    readonly property int workspacesPerScreen: mine.workspacesPerScreen ?? file.workspacesPerScreen
    readonly property real latitude: mine.latitude ?? file.latitude
    readonly property real longitude: mine.longitude ?? file.longitude
    readonly property bool clock24: mine.clock24 ?? file.clock24
    readonly property string wallpapers: mine.wallpapers ?? file.wallpapers
    readonly property string terminal: mine.terminal ?? file.terminal
    readonly property string rebuild: mine.rebuild ?? file.rebuild
    readonly property string flake: mine.flake ?? file.flake
    readonly property string ollamaUrl: mine.ollamaUrl ?? file.ollamaUrl
    property alias model: file.model
    readonly property var holidays: mine.holidays ?? file.holidays
    readonly property bool passwordPrompts: mine.passwordPrompts ?? file.passwordPrompts
    readonly property int remindBefore: mine.remindBefore ?? file.remindBefore
    readonly property string sharedFolder: mine.sharedFolder ?? file.sharedFolder
    property alias lockAfter: file.lockAfter
    property alias screenOffAfter: file.screenOffAfter
    property alias sleepAfter: file.sleepAfter
    readonly property string ollamaFar: mine.ollamaFar ?? file.ollamaFar
    property alias calendars: file.calendars
    readonly property bool hotEdge: mine.hotEdge ?? file.hotEdge
    readonly property string font: mine.font ?? file.font
    readonly property string mono: mine.mono ?? file.mono
    readonly property real textScale: mine.textScale ?? file.textScale
    readonly property var languages: mine.languages ?? file.languages
    readonly property int context: mine.context ?? file.context
    readonly property string searchUrl: mine.searchUrl ?? file.searchUrl
    readonly property var privateApps: mine.privateApps ?? file.privateApps

    // What the weather calls the place
    readonly property string town: (mine.town ?? "") !== "" ? mine.town
        : Math.abs(latitude - 48.8566) < 0.01 && Math.abs(longitude - 2.3522) < 0.01 ? "Paris" : latitude.toFixed(2) + ", " + longitude.toFixed(2)

    readonly property string home: Quickshell.env("HOME") ?? ""
    readonly property string wallpaperFolder: wallpapers.replace(/^~/, home)

    FileView {
        path: (Quickshell.env("XDG_CONFIG_HOME") ?? (root.home + "/.config")) + "/halfmoon/config.json"
        watchChanges: true
        printErrors: false
        blockLoading: true
        onFileChanged: reload()

        JsonAdapter {
            id: file
            property string mainScreen: ""            // e.g. "DP-1"; empty: first screen
            property int workspacesPerScreen: 3       // with one screen you get twice as many
            property real latitude: 48.8566           // Paris
            property real longitude: 2.3522
            property bool clock24: false
            property string wallpapers: "~/Pictures/Wallpapers"
            property string terminal: "kitty"
            property string rebuild: "sudo nixos-rebuild switch"
            property string flake: ""                 // folder of your NixOS configuration; empty: found by itself
            property string ollamaUrl: "http://127.0.0.1:11434"
            property bool passwordPrompts: true       // ask for admin rights in the shell's style
            property var holidays: "FR"               // countries, as "FR, ES". FR-ALSACE is known too. "" for none
            property int remindBefore: 10             // minutes before an event, 0 for never
            property string sharedFolder: ""          // where your events are, to share them another way
            property real lockAfter: 10               // minutes without touching anything, 0 for never
            property real screenOffAfter: 12
            property real sleepAfter: 20              // on battery only
            property string ollamaFar: ""             // another computer of yours, used whenever it answers
            property string searchUrl: "http://127.0.0.1:8899"   // SearXNG, for web search
            property string model: ""                 // empty: first installed model
            property var calendars: []                // [{ "name": "Work", "url": "https://....ics" }]
            property bool hotEdge: true               // bottom edge opens the launcher
            property string font: "Figtree"
            property string mono: "IBM Plex Mono"
            property real textScale: 1.1              // 1 is the original size
            property var languages: ["English", "French"]   // Translate goes to the first, or from it to the second
            // Copies made while one of these is in front are never saved.
            property var privateApps: ["keepassxc", "bitwarden", "1password"]
            property int context: 8192                // how much of a chat the model keeps in mind
        }
    }
}
