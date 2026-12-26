import QtQuick
import Quickshell

// The Command Center: one app for what does not need a place on the bar.
FloatingWindow {
    id: win
    title: "Halfmoon Command Center"
    implicitWidth: 960
    implicitHeight: 780
    minimumSize: Qt.size(760, 600)
    color: Theme.panel
    onVisibleChanged: if (!visible) Ui.command = ""
    onClosed: Ui.command = ""

    readonly property var pages: [
        { name: "focus", text: "Focus", icon: "focus", note: Focus.on ? Focus.brief : "" },
        { name: "den", text: "Den", icon: "snow", note: "" },
        { name: "phone", text: "Phone", icon: "phone", note: Phone.phone && Phone.phone.charge >= 0 ? Phone.phone.charge + "%" : "" },
        { name: "screens", text: "Screens", icon: "screen", note: "" },
        { name: "sleep", text: "Sleep", icon: "moon", note: !Tools.awake ? "" : Rest.until > 0 ? Rest.left : "Awake" },
        { name: "print", text: "Print", icon: "print", note: Printers.sent.length > 0 ? "Printing" : "" },
        { name: "shortcuts", text: "Shortcuts", icon: "keys", note: "" },
        { name: "system", text: "System", icon: "flake", note: Versions.busy !== "" ? "Working" : Versions.restart ? "Restart" : (Versions.newer ?? []).length > 0 ? String(Versions.newer.length) : "" },
        { name: "settings", text: "Settings", icon: "gear", note: "" }
    ]

    Rectangle {
        id: side
        readonly property bool slim: Settings.commandSlim
        width: slim ? 64 : 214
        height: parent.height
        color: Theme.deep
        clip: true
        Behavior on width { Spring { duration: 220 } }
        Heading { x: 22; y: 14; height: 40; visible: !side.slim; text: "Command Center" }
        IconButton {
            x: side.slim ? 12 : parent.width - width - 10
            y: 14
            width: 40
            height: 40
            icon: side.slim ? "next" : "prev"
            onClicked: Settings.commandSlim = !Settings.commandSlim
        }
        Column {
            x: 10
            y: 66
            width: parent.width - 20
            spacing: 4
            Repeater {
                model: win.pages
                ListRow {
                    id: entry
                    required property var modelData
                    width: parent.width
                    height: 44
                    icon: modelData.icon
                    text: side.slim ? "" : modelData.text
                    note: side.slim ? "" : modelData.note
                    chosen: Ui.command === modelData.name
                    onClicked: Ui.command = modelData.name
                    // Without room for words, a dot says there is something to see.
                    Rectangle {
                        visible: side.slim && entry.modelData.note !== ""
                        x: 31
                        y: 8
                        width: 7
                        height: 7
                        radius: 4
                        color: Theme.accent
                    }
                }
            }
        }
    }
    Loader {
        id: page
        x: side.width
        width: parent.width - side.width
        height: parent.height
        // Closing it empties the name first, so the last page stays until then.
        sourceComponent: ({ focus: focusPage, den: denPage, phone: phonePage, screens: screensPage, sleep: sleepPage, print: printPage, shortcuts: shortcutsPage, system: systemPage, settings: settingsPage })[Ui.command || Ui.lastCommand] ?? focusPage
    }
    Component { id: focusPage; FocusPage {} }
    Component { id: denPage; DenPage {} }
    Component { id: phonePage; PhonePage {} }
    Component { id: screensPage; ScreensPage {} }
    Component { id: sleepPage; SleepPage {} }
    Component { id: printPage; PrintPage {} }
    Component { id: shortcutsPage; ShortcutsPage {} }
    Component { id: systemPage; SystemPage {} }
    Component { id: settingsPage; SettingsPage {} }

    IconButton { anchors.right: parent.right; anchors.rightMargin: 22; y: 14; width: 40; height: 40; icon: "x"; iconSize: 15; onClicked: Ui.command = "" }
}
