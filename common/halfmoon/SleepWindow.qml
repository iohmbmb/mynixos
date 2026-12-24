import QtQuick
import Quickshell
import Quickshell.Services.UPower

// Whether and when the computer locks, goes dark and sleeps.
FloatingWindow {
    id: win
    title: "Halfmoon Sleep"
    implicitWidth: 620
    implicitHeight: 700
    minimumSize: Qt.size(560, 420)
    color: Theme.panel
    onVisibleChanged: if (!visible) Ui.sleepWindow = false
    onClosed: Ui.sleepWindow = false

    readonly property bool portable: UPower.displayDevice?.isLaptopBattery ?? false
    function say(m) { return m === 0 ? "Never" : m >= 60 ? (m / 60) + " h" : m + " min"; }

    Heading { x: 24; y: 14; height: 40; text: "Sleep and lock" }
    Row {
        anchors.right: parent.right
        anchors.rightMargin: 22
        y: 14
        spacing: 8
        TextButton { height: 40; text: "Lock now"; onClicked: Ui.lockRequested() }
        TextButton { height: 40; text: "Sleep now"; onClicked: Rest.sleepNow() }
        IconButton { width: 40; height: 40; icon: "x"; iconSize: 15; onClicked: Ui.sleepWindow = false }
    }

    Flickable {
        x: 22
        y: 66
        width: parent.width - 44
        height: parent.height - y
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        contentWidth: width
        contentHeight: page.implicitHeight + 24
        Column {
            id: page
            width: parent.width
            spacing: 10

            Rectangle {
                width: parent.width
                height: stay.implicitHeight + 32
                radius: 16
                color: Tools.awake ? Theme.raised : Theme.deep
                border.width: Tools.awake ? 2 : 0
                border.color: Theme.accent
                Column {
                    id: stay
                    x: 16
                    y: 16
                    width: parent.width - 32
                    spacing: 12
                    Label { text: Tools.awake ? (Rest.until > 0 ? "Staying awake for " + Rest.left : "Staying awake until you turn it off") : "Resting as set below"; font.pixelSize: Theme.px(17); font.weight: Font.Bold }
                    Label { width: parent.width; wrapMode: Text.WordWrap; color: Theme.dim; text: "While it stays awake it does not lock, go dark or sleep by itself. Videos and calls do the same on their own." }
                    Flow {
                        width: parent.width
                        spacing: 8
                        TextButton { height: 40; text: "1 hour"; onClicked: Rest.stay(60) }
                        TextButton { height: 40; text: "3 hours"; onClicked: Rest.stay(180) }
                        TextButton { height: 40; text: "Until I turn it off"; onClicked: Rest.stay(0) }
                        TextButton { height: 40; visible: Tools.awake; active: true; text: "Let it rest"; onClicked: Rest.rest() }
                    }
                }
            }

            Repeater {
                model: [
                    { what: "lock", title: "Lock the screen", choices: [2, 5, 10, 20, 30, 0], show: true },
                    { what: "screen", title: "Turn the screens off", choices: [2, 5, 12, 20, 30, 0], show: true },
                    { what: "battery", title: "Sleep, on battery", choices: [10, 20, 30, 60, 0], show: win.portable },
                    { what: "plugged", title: win.portable ? "Sleep, plugged in" : "Sleep", choices: [20, 30, 60, 120, 0], show: true }
                ]
                Column {
                    id: one
                    required property var modelData
                    readonly property real now: Rest[modelData.what]
                    // A time from config.json is shown too, even if it is another one.
                    readonly property var choices: modelData.choices.includes(now) ? modelData.choices : [now].concat(modelData.choices)
                    width: page.width
                    visible: modelData.show
                    spacing: 8
                    Heading { height: 34; verticalAlignment: Text.AlignBottom; text: one.modelData.title }
                    Flow {
                        width: parent.width
                        spacing: 8
                        Repeater {
                            model: one.choices
                            TextButton {
                                required property real modelData
                                height: 40
                                active: one.now === modelData
                                text: win.say(modelData)
                                onClicked: Rest.choose(one.modelData.what, modelData)
                            }
                        }
                    }
                }
            }
            Label {
                width: parent.width
                wrapMode: Text.WordWrap
                visible: Rest.lock === 0
                color: Theme.warn
                text: "The screen never locks by itself, so anyone can use the computer when you walk away. It still locks before it sleeps."
            }
            ToggleRow { width: parent.width; height: 44; visible: win.portable; text: "Keep going with the lid closed"; on: Settings.lidOpen; onFlipped: Settings.lidOpen = !Settings.lidOpen }
            Label {
                width: parent.width
                wrapMode: Text.WordWrap
                visible: win.portable && Settings.lidOpen
                color: Theme.warn
                text: "Do not put it in a bag like this: it keeps running and can get hot."
            }
        }
    }
}
