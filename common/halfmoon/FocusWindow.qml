import QtQuick
import Quickshell

// The focus timer, with company.
FloatingWindow {
    id: win
    title: "Halfmoon Focus"
    implicitWidth: 460
    implicitHeight: 620
    minimumSize: Qt.size(400, 420)
    color: Theme.panel
    onVisibleChanged: if (!visible) Ui.focusWindow = false
    onClosed: Ui.focusWindow = false

    Heading { x: 24; y: 14; height: 40; text: "Focus" }
    IconButton { anchors.right: parent.right; anchors.rightMargin: 22; y: 14; width: 40; height: 40; icon: "x"; iconSize: 15; onClicked: Ui.focusWindow = false }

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
            spacing: 12

            Mascot { visible: Settings.mascot !== "none"; anchors.horizontalCenter: parent.horizontalCenter; size: 150; mood: Focus.mood }
            Label { width: parent.width; horizontalAlignment: Text.AlignHCenter; mono: true; font.pixelSize: Theme.px(54); font.weight: Font.Bold; text: Focus.clock; color: Focus.paused ? Theme.dim : Theme.text }
            Label { width: parent.width; horizontalAlignment: Text.AlignHCenter; text: Focus.words; color: Theme.dim }
            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 8
                Repeater {
                    model: Focus.rounds
                    Rectangle {
                        required property int index
                        readonly property int done: Focus.on ? (Focus.round - 1) % Focus.rounds + (Focus.resting ? 1 : 0) : 0
                        width: 10
                        height: 10
                        radius: 5
                        color: index < done ? Theme.accent : Theme.off
                    }
                }
            }
            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 8
                TextButton { height: 44; visible: !Focus.on; active: true; text: "Start"; onClicked: Focus.start() }
                TextButton { height: 44; visible: Focus.on; active: Focus.paused; text: Focus.paused ? "Go on" : "Pause"; onClicked: Focus.pause() }
                TextButton { height: 44; visible: Focus.on; text: Focus.resting ? "Skip the break" : "Break now"; onClicked: Focus.next(false) }
                TextButton { height: 44; visible: Focus.on; text: "Stop"; onClicked: Focus.stop() }
            }

            Repeater {
                model: [
                    { what: "work", title: "Work", choices: [15, 25, 45, 60, 90] },
                    { what: "rest", title: "Break", choices: [3, 5, 10, 15] },
                    { what: "longRest", title: "Long break, after four rounds", choices: [10, 15, 20, 30] }
                ]
                Column {
                    id: one
                    required property var modelData
                    readonly property int now: Focus[modelData.what]
                    width: page.width
                    spacing: 8
                    Heading { height: 30; verticalAlignment: Text.AlignBottom; text: one.modelData.title }
                    Flow {
                        width: parent.width
                        spacing: 8
                        Repeater {
                            model: one.modelData.choices.includes(one.now) ? one.modelData.choices : [one.now].concat(one.modelData.choices)
                            TextButton {
                                required property int modelData
                                height: 38
                                size: 13
                                active: one.now === modelData
                                text: modelData + " min"
                                onClicked: Focus.set({ [one.modelData.what]: modelData })
                            }
                        }
                    }
                }
            }
            Label { width: parent.width; wrapMode: Text.WordWrap; font.pixelSize: Theme.px(13); color: Theme.dim; text: "Notifications wait in the control centre while you work. New lengths count from the next round." }
        }
    }
}
