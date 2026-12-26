import QtQuick
import "lib/den.js" as Rooms

// Where Nival lives, and when it may come out.
Item {
    id: win

    readonly property var next: Rooms.next(Pal.rounds)

    Heading { x: 24; y: 14; height: 40; text: Pal.name + "'s den" }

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
            spacing: 14

            Den { id: den; anchors.horizontalCenter: parent.horizontalCenter; room: page.width; radius: 0 }

            Item {
                width: parent.width
                height: 48
                Label { font.pixelSize: Theme.px(19); font.weight: Font.Bold; text: Pal.rounds + (Pal.rounds === 1 ? " focus round finished" : " focus rounds finished") }
                Label {
                    y: 27
                    color: Theme.dim
                    text: win.next ? (win.next.n - Pal.rounds === 1 ? "One more" : win.next.n - Pal.rounds + " more") + " until the " + win.next.name.toLowerCase() : "The den is complete. Drag things where you like them."
                }
                TextButton { anchors.right: parent.right; height: 44; active: !Focus.on; text: Focus.on ? "To the timer" : "Start a round"; onClicked: { if (!Focus.on) Focus.start(); Ui.command = "focus"; } }
            }
            Flow {
                width: parent.width
                spacing: 6
                Repeater {
                    model: Rooms.things
                    Rectangle {
                        id: chip
                        required property var modelData
                        readonly property bool got: Pal.rounds >= modelData.n
                        width: words.implicitWidth + 24
                        height: 32
                        radius: 10
                        color: got ? Theme.raised : Theme.deep
                        Label { id: words; anchors.centerIn: parent; font.pixelSize: Theme.px(13); color: chip.got ? Theme.text : Theme.dim; text: chip.modelData.name + (chip.got ? "" : ", round " + chip.modelData.n) }
                    }
                }
            }

            Label { width: parent.width; visible: !Pal.there; wrapMode: Text.WordWrap; color: Theme.warn; text: "It is hidden. To see it again, click the assistant's name and choose Ice or Your colours." }
            Column {
                width: parent.width
                visible: Pal.there
                spacing: 8
                Heading { height: 34; verticalAlignment: Text.AlignBottom; text: "Walks on your desktop" }
                Flow {
                    width: parent.width
                    spacing: 8
                    Repeater {
                        model: [["never", "Never"], ["some", "Now and then"], ["often", "Often"]]
                        TextButton {
                            required property var modelData
                            height: 40
                            active: Settings.strolls === modelData[0]
                            text: modelData[1]
                            onClicked: Settings.strolls = modelData[0]
                        }
                    }
                }
                ToggleRow { width: parent.width; height: 40; visible: Settings.strolls !== "never"; text: "Nap on a window while you are away"; on: Settings.naps; onFlipped: Settings.naps = !Settings.naps }
                Flow {
                    width: parent.width
                    spacing: 8
                    TextButton { height: 40; visible: !Pal.out; text: "Call it out"; onClicked: Pal.call(false) }
                    TextButton { height: 40; visible: !Pal.out; text: "Play with a snowball"; onClicked: Pal.call(true) }
                    TextButton { height: 40; visible: Pal.out; text: "Send it home"; onClicked: Pal.home() }
                }
                Label { width: parent.width; visible: Pal.word !== ""; wrapMode: Text.WordWrap; color: Theme.warn; text: Pal.word }
                Label {
                    width: parent.width
                    wrapMode: Text.WordWrap
                    font.pixelSize: Theme.px(13)
                    color: Theme.dim
                    text: "Click it to pet it, drag it to pick it up, and right-click it (or press for a moment) for a snowball to throw. It stays home by itself while you focus, in silent mode, on battery and in full screen."
                }
            }
        }
    }
}
