pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Your settings live in ~/.config/halfmoon/config.json. Every key is optional,
// so each computer can have its own file and share the rest of the shell.
Singleton {
    id: root

    property alias mainScreen: file.mainScreen
    property alias workspacesPerScreen: file.workspacesPerScreen
    property alias latitude: file.latitude
    property alias longitude: file.longitude
    property alias clock24: file.clock24
    property alias wallpapers: file.wallpapers
    property alias terminal: file.terminal
    property alias rebuild: file.rebuild
    property alias flake: file.flake
    property alias ollamaUrl: file.ollamaUrl
    property alias model: file.model
    property alias holidays: file.holidays
    property alias passwordPrompts: file.passwordPrompts
    property alias remindBefore: file.remindBefore
    property alias sharedFolder: file.sharedFolder
    property alias lockAfter: file.lockAfter
    property alias screenOffAfter: file.screenOffAfter
    property alias sleepAfter: file.sleepAfter
    property alias ollamaFar: file.ollamaFar
    property alias calendars: file.calendars
    property alias hotEdge: file.hotEdge
    property alias font: file.font
    property alias mono: file.mono
    property alias textScale: file.textScale
    property alias languages: file.languages
    property alias context: file.context
    property alias searchUrl: file.searchUrl
    property alias privateApps: file.privateApps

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
            property string holidays: "FR"            // FR, FR-ALSACE, BE, LU, DE, or "" for none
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
