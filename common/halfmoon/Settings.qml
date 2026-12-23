pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// What the shell remembers by itself, in ~/.local/state/quickshell.
Singleton {
    id: root

    property alias wallpaper: file.wallpaper
    property alias match: file.match
    property alias palette: file.palette
    property alias docked: file.docked
    property alias silent: file.silent
    property alias nightLight: file.nightLight
    property alias warmth: file.warmth
    property alias events: file.events
    property alias hiddenCalendars: file.hiddenCalendars
    property alias lockProven: file.lockProven
    property alias model: file.model
    property alias filesList: file.filesList
    property alias filesHidden: file.filesHidden
    property alias greeterUser: file.greeterUser
    property alias greeterSession: file.greeterSession

    FileView {
        id: view
        path: Quickshell.statePath("settings.json")
        printErrors: false
        blockLoading: true
        onAdapterUpdated: save.restart()

        JsonAdapter {
            id: file
            property string wallpaper: ""
            property bool match: true
            property string palette: "Graphite"
            property bool docked: false
            property bool silent: false
            property bool nightLight: false
            property real warmth: 0.4
            property var events: []            // [{ day: 20261223, title: "..." }]
            property var hiddenCalendars: []
            property string model: ""          // the one picked in the assistant
            property bool filesList: false     // rows instead of tiles
            property bool filesHidden: false
            property string greeterUser: ""
            property string greeterSession: ""
            property bool lockProven: false    // a password has opened the lock once
        }
    }
    Timer {
        id: save
        interval: 250
        onTriggered: view.writeAdapter()
    }
}
