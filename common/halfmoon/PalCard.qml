import QtQuick

// When Nival may come out of its den.
Rectangle {
    id: root
    signal done()
    width: 330
    height: page.implicitHeight + 28
    radius: 16
    color: Theme.panel
    border.width: 1
    border.color: Theme.raised
    // So a click here does not reach the room.
    TapHandler { gesturePolicy: TapHandler.ReleaseWithinBounds }
    Column {
        id: page
        x: 14
        y: 14
        width: parent.width - 28
        spacing: 10
        Label { width: parent.width; visible: !Pal.there; wrapMode: Text.WordWrap; color: Theme.dim; text: "It is hidden. Click the assistant's name to choose its colours again." }
        Heading { visible: Pal.there; text: "Walks on your desktop" }
        Flow {
            width: parent.width
            visible: Pal.there
            spacing: 6
            Repeater {
                model: [["never", "Never"], ["some", "Now and then"], ["often", "Often"]]
                TextButton {
                    required property var modelData
                    height: 34
                    size: 13
                    active: Settings.strolls === modelData[0]
                    text: modelData[1]
                    onClicked: Settings.strolls = modelData[0]
                }
            }
        }
        ToggleRow { width: parent.width; height: 34; visible: Pal.walks; text: "Naps while you are away"; on: Settings.naps; onFlipped: Settings.naps = !Settings.naps }
        Flow {
            width: parent.width
            visible: Pal.there
            spacing: 6
            TextButton { height: 34; size: 13; visible: !Pal.out; text: "Call it out"; onClicked: { root.done(); Pal.call(false); } }
            TextButton { height: 34; size: 13; visible: !Pal.out; text: "Throw a snowball"; onClicked: { root.done(); Pal.call(true); } }
            TextButton { height: 34; size: 13; visible: Pal.out; text: "Send it home"; onClicked: Pal.home() }
        }
        Label { width: parent.width; visible: Pal.word !== ""; wrapMode: Text.WordWrap; font.pixelSize: Theme.px(13); color: Theme.warn; text: Pal.word }
        Label { width: parent.width; visible: Pal.there; wrapMode: Text.WordWrap; font.pixelSize: Theme.px(12); color: Theme.dim; text: "Click it to pet it, drag it to pick it up, right-click it for a snowball." }
    }
}
