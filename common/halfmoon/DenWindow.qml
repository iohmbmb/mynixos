import QtQuick
import Quickshell
import "lib/den.js" as Rooms

// Nival's den, where you focus: the room, the timer, and what comes next.
FloatingWindow {
    id: win
    title: "Halfmoon Den"
    implicitWidth: Math.max(AppSize.width, minimumSize.width)
    implicitHeight: Math.max(AppSize.height, minimumSize.height)
    minimumSize: Qt.size(520, 400)
    color: Theme.panel
    onVisibleChanged: if (!visible) Ui.denWindow = false
    onClosed: Ui.denWindow = false

    property bool about: false         // Nival's own settings
    property bool times: false         // how long the rounds are

    Rectangle {
        width: parent.width
        height: parent.height - strip.height
        color: "#082630"
        clip: true
        Den {
            anchors.centerIn: parent
            room: Math.min(win.width, (win.height - strip.height) * Rooms.width / Rooms.height)
        }
    }
    // Something new
    Rectangle {
        anchors.horizontalCenter: parent.horizontalCenter
        y: Pal.gift !== "" ? 18 : -60
        Behavior on y { Spring { duration: 420 } }
        width: news.implicitWidth + 32
        height: 40
        radius: 12
        color: Theme.accent
        Label { id: news; x: 16; height: parent.height; font.weight: Font.Bold; color: Theme.ink; text: Pal.gift !== "" ? "New: " + Pal.gift : "" }
    }
    Timer { running: Pal.gift !== ""; interval: 6000; onTriggered: Pal.gift = "" }

    Row {
        anchors.right: parent.right
        anchors.rightMargin: 14
        y: 14
        spacing: 6
        z: 2
        Press {
            width: called.implicitWidth + 44
            height: 36
            idle: Theme.panel
            onClicked: win.about = !win.about
            Label { id: called; x: 14; height: parent.height; font.weight: Font.DemiBold; text: Pal.name }
            Icon { anchors.right: parent.right; anchors.rightMargin: 12; anchors.verticalCenter: parent.verticalCenter; name: "down"; size: 12 }
        }
        IconButton { width: 36; height: 36; idle: Theme.panel; icon: "x"; iconSize: 14; onClicked: Ui.denWindow = false }
    }
    PalCard {
        visible: win.about
        z: 2
        anchors.right: parent.right
        anchors.rightMargin: 14
        y: 58
        onDone: win.about = false
    }

    Item {
        id: strip
        anchors.bottom: parent.bottom
        width: parent.width
        height: Math.max(clock.height, side.implicitHeight) + 40
        Column {
            id: clock
            x: 24
            anchors.verticalCenter: parent.verticalCenter
            spacing: 2
            Label { mono: true; font.pixelSize: Theme.px(46); font.weight: Font.DemiBold; text: Focus.clock; color: Focus.paused ? Theme.dim : Theme.text }
            Label { width: 190; elide: Text.ElideRight; font.pixelSize: Theme.px(13); color: Theme.dim; text: Focus.short_ }
        }
        Column {
            id: side
            x: 236
            width: parent.width - x - 24
            anchors.verticalCenter: parent.verticalCenter
            spacing: 12
            DenProgress { width: parent.width }
            Item {
                width: parent.width
                height: 38
                Row {
                    spacing: 6
                    TextButton { height: 38; visible: !Focus.on; active: true; text: "Start"; onClicked: { win.times = false; Focus.start(); } }
                    TextButton { height: 38; visible: Focus.on; active: Focus.paused; text: Focus.paused ? "Go on" : "Pause"; onClicked: Focus.pause() }
                    TextButton { height: 38; visible: Focus.on; text: Focus.resting ? "Skip the break" : "Break now"; onClicked: Focus.next(false) }
                    TextButton { height: 38; visible: Focus.on; idle: "transparent"; text: "Stop"; onClicked: Focus.stop() }
                }
                Press {
                    visible: !Focus.on
                    anchors.right: parent.right
                    width: long_.implicitWidth + 38
                    height: parent.height
                    onClicked: win.times = !win.times
                    Label { id: long_; x: 10; height: parent.height; font.pixelSize: Theme.px(13); color: Theme.dim; text: Focus.work + " min, then " + Focus.rest + " min off" }
                    Icon { anchors.right: parent.right; anchors.rightMargin: 9; anchors.verticalCenter: parent.verticalCenter; name: "down"; size: 12; color: Theme.dim }
                }
            }
            Repeater {
                model: win.times && !Focus.on ? [
                    { what: "work", title: "Work", choices: [15, 25, 45, 60, 90] },
                    { what: "rest", title: "Break", choices: [3, 5, 10, 15] },
                    { what: "longRest", title: "Fourth", choices: [10, 15, 20, 30] }
                ] : []
                Row {
                    id: one
                    required property var modelData
                    readonly property int now: Focus[modelData.what]
                    spacing: 6
                    Label { width: 62; height: 32; font.pixelSize: Theme.px(13); color: Theme.dim; text: one.modelData.title }
                    Repeater {
                        model: one.modelData.choices.includes(one.now) ? one.modelData.choices : [one.now].concat(one.modelData.choices)
                        TextButton {
                            required property int modelData
                            height: 32
                            size: 13
                            active: one.now === modelData
                            text: modelData + " min"
                            onClicked: Focus.set({ [one.modelData.what]: modelData })
                        }
                    }
                }
            }
        }
    }
}
