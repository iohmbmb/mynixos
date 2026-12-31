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
    property alias warmPlan: file.warmPlan
    property alias warmFrom: file.warmFrom
    property alias warmTo: file.warmTo
    property alias warmOver: file.warmOver
    property alias warmHeld: file.warmHeld
    property alias events: file.events
    property alias device: file.device
    property alias syncWith: file.syncWith
    property alias timers: file.timers
    property alias hiddenCalendars: file.hiddenCalendars
    property alias feeds: file.feeds
    property alias lockProven: file.lockProven
    property alias model: file.model
    property alias farModel: file.farModel
    property alias think: file.think
    property alias preload: file.preload
    property alias lean: file.lean
    property alias wasSlow: file.wasSlow
    property alias cloud: file.cloud
    property alias cloudModels: file.cloudModels
    property alias cloudCan: file.cloudCan
    property alias cloudUrl: file.cloudUrl
    property alias cloudLooks: file.cloudLooks
    property alias skills: file.skills
    property alias writeIn: file.writeIn
    property alias readIn: file.readIn
    property alias gestures: file.gestures
    property alias touchAlways: file.touchAlways
    property alias rotate: file.rotate
    property alias rest: file.rest
    property alias lidOpen: file.lidOpen
    property alias botName: file.botName
    property alias botStyle: file.botStyle
    property alias botLength: file.botLength
    property alias botNote: file.botNote
    property alias mascot: file.mascot
    property alias dress: file.dress
    property alias strolls: file.strolls
    property alias naps: file.naps
    property alias den: file.den
    property alias config: file.config
    property alias weekView: file.weekView
    property alias news: file.news
    property alias appSize: file.appSize
    property alias tone: file.tone
    property alias routines: file.routines
    property alias screens: file.screens
    property alias pins: file.pins
    property alias commandSlim: file.commandSlim
    property alias mainScreen: file.mainScreen
    property alias focus: file.focus
    property alias focusTimes: file.focusTimes
    property alias touchSense: file.touchSense
    property alias touchKeyboard: file.touchKeyboard
    property alias writeNever: file.writeNever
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
            property bool nightLight: false     // the warm light, when switched by hand
            property string warmPlan: "hand"    // or sun, or hours, see Warm.qml
            property int warmFrom: 1200         // minutes of the day
            property int warmTo: 420
            property int warmOver: 30
            property var warmHeld: ({})         // { on, until }: switched against the plan
            property real warmth: 0.4
            property var syncWith: []          // [{ id, name }]: who shares the calendar, see Shared.qml
            property string device: ""         // names this computer's file, see Shared.qml
            property var timers: []            // [{ id, at, text }]
            property var events: []            // before Shared.qml, moved over once
            property var hiddenCalendars: []
            property var feeds: []             // the same
            property string model: ""          // the one picked in the assistant
            property string farModel: ""       // and on the other computer, see ollamaFar
            property bool preload: true        // load the model when the panel opens
            property string cloud: ""          // the cloud service in use, see Cloud.qml. Empty: your computer
            property var cloudModels: ({})     // service -> model
            property var cloudCan: ({})        // what the one in use can do
            property string cloudUrl: ""       // address of the "Other" one
            property bool cloudLooks: false    // it may look at the calendar, files and windows
            property bool think: false         // let the model reason before it answers
            property bool skills: true         // off: it only talks, and starts faster
            property var gestures: ({})        // the ones you changed: "swipe 3 left" -> what it does
            property bool touchAlways: false   // gestures in laptop mode too
            property var rest: ({})            // { lock, screen, battery, plugged } in minutes
            property bool lidOpen: false       // keep going with the lid closed
            property string botName: ""        // what you call the assistant
            property string botStyle: "plain"  // see Persona.qml
            property string botLength: "short"
            property string botNote: ""        // in your own words
            property bool dress: true          // it dresses for the season
            property string strolls: "some"    // Nival walks on your windows: never, some or often
            property bool naps: true           // and naps there while you are away
            property var den: ({})             // { rounds, spots }, see Pal.qml
            property var config: ({})          // what the Settings page changed in config.json, see Config.qml
            property var appSize: []           // of a new kitty window, see AppSize.qml
            property var news: ({})            // your daily paper, see News.qml
            property var tone: []              // seven knobs in decibels, see Tone.qml
            property bool weekView: false      // the calendar shows a week with its hours
            property bool lean: true           // on a processor, only offer the skills a question hints at
            property bool wasSlow: false       // the model ran on the processor last time
            property var routines: []          // [{ name, steps: [{ skill, args }] }], see Routines.qml
            property var pins: []              // folders you pinned in Files
            property bool commandSlim: false   // the Command Center shows only icons on its left side
            property var screens: ({})         // the screens that are connected -> how they are arranged, see Screens.qml
            property string mainScreen: ""     // the one chosen there
            property var focus: ({})           // the running focus timer, see Focus.qml
            property var focusTimes: ({})      // { work, rest, longRest } in minutes
            property string mascot: "ice"      // its colours: ice, theme, or none to hide it
            property bool rotate: true         // the picture follows the tablet
            property real touchSense: 0.5
            property int touchKeyboard: 300    // height of the on-screen keyboard
            property var writeIn: []           // folders the assistant may write in
            property var readIn: []            // folders it may read in
            property var writeNever: []        // and those it is kept out of, for both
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
