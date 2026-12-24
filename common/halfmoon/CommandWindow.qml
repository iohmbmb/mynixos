import QtQuick
import Quickshell

// The Command Center: one app for what does not need a place on the bar.
FloatingWindow {
    id: win
    title: "Halfmoon Command Center"
    implicitWidth: 960
    implicitHeight: 780
    minimumSize: Qt.size(760, 460)
    color: Theme.panel
    onVisibleChanged: if (!visible) Ui.command = ""
    onClosed: Ui.command = ""

    readonly property var pages: [
        { name: "focus", text: "Focus", icon: "focus", note: Focus.on ? Focus.brief : "" },
        { name: "phone", text: "Phone", icon: "phone", note: Phone.phone && Phone.phone.charge >= 0 ? Phone.phone.charge + "%" : "" },
        { name: "screens", text: "Screens", icon: "screen", note: "" },
        { name: "sleep", text: "Sleep", icon: "moon", note: !Tools.awake ? "" : Rest.until > 0 ? Rest.left : "Awake" },
        { name: "print", text: "Print", icon: "print", note: Printers.sent.length > 0 ? "Printing" : "" },
        { name: "system", text: "System", icon: "flake", note: Versions.busy !== "" ? "Working" : Versions.restart ? "Restart" : (Versions.newer ?? []).length > 0 ? String(Versions.newer.length) : "" }
    ]

    Rectangle {
        id: side
        width: 200
        height: parent.height
        color: Theme.deep
        Heading { x: 22; y: 14; height: 40; text: "Command Center" }
        Column {
            x: 10
            y: 66
            width: parent.width - 20
            spacing: 4
            Repeater {
                model: win.pages
                ListRow {
                    required property var modelData
                    width: parent.width
                    height: 44
                    icon: modelData.icon
                    text: modelData.text
                    note: modelData.note
                    chosen: Ui.command === modelData.name
                    onClicked: Ui.command = modelData.name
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
        sourceComponent: ({ focus: focusPage, phone: phonePage, screens: screensPage, sleep: sleepPage, print: printPage, system: systemPage })[Ui.command || Ui.lastCommand] ?? focusPage
    }
    Component { id: focusPage; FocusPage {} }
    Component { id: phonePage; PhonePage {} }
    Component { id: screensPage; ScreensPage {} }
    Component { id: sleepPage; SleepPage {} }
    Component { id: printPage; PrintPage {} }
    Component { id: systemPage; SystemPage {} }

    IconButton { anchors.right: parent.right; anchors.rightMargin: 22; y: 14; width: 40; height: 40; icon: "x"; iconSize: 15; onClicked: Ui.command = "" }
}
