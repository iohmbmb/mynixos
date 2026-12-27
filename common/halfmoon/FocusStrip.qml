import QtQuick
import Quickshell
import Quickshell.Widgets
import "lib/den.js" as Rooms

// A look into the den, in the control centre. Click it to go in; the round button
// starts a round from here.
ClippingRectangle {
    id: root
    signal opened()
    height: 78
    radius: 12
    color: "#082630"

    Den {
        id: den
        readonly property bool atDesk: busy && inside && desk !== null
        // Whole dots, and never narrower than the strip.
        room: Rooms.width * Math.ceil(root.width * dots / Rooms.width) / dots
        x: Math.round((root.width - width) / 2)
        // The floor, or a little higher while Nival works at its desk.
        property real top_: atDesk ? 50 : 79
        Behavior on top_ { Spring { duration: 500 } }
        y: -Math.round(top_) * cell
    }
    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: root.opened()
    }
    Rectangle {
        x: 8
        y: 8
        width: words.implicitWidth + 20
        height: 28
        radius: 9
        color: Theme.panel
        Row {
            id: words
            x: 10
            height: parent.height
            spacing: 9
            Label { height: parent.height; font.weight: Font.Bold; text: !Focus.on ? "The den" : Focus.resting ? "Break" : "Round " + Focus.round }
            Label { height: parent.height; mono: true; color: Focus.on && !Focus.paused ? Theme.text : Theme.dim; text: Focus.on ? Focus.clock : Focus.work + " min" }
        }
    }
    IconButton {
        readonly property bool runs: Focus.on && !Focus.paused
        anchors.right: parent.right
        anchors.rightMargin: 8
        y: 8
        width: 36
        height: 36
        radius: 18
        idle: Theme.raised
        active: !runs
        icon: runs ? "pause" : "play"
        iconSize: 15
        onClicked: Focus.on ? Focus.pause() : Focus.start()
    }
}
