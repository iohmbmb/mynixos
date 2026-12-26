import QtQuick

// The den in the control centre: the words open the den, the round button starts.
Rectangle {
    id: root
    signal opened()
    height: 62
    radius: 12
    color: Theme.deep
    Press {
        width: go.x - 8
        height: parent.height
        radius: 12
        onClicked: root.opened()
        Icon { x: 16; anchors.verticalCenter: parent.verticalCenter; name: Focus.resting ? "cup" : "focus"; size: 21 }
        Label { x: 52; y: 11; font.weight: Font.Bold; text: !Focus.on ? "The den" : Focus.resting ? "Break" : "Focus, round " + Focus.round }
        Label { x: 52; y: 33; width: time.x - x - 8; elide: Text.ElideRight; font.pixelSize: Theme.px(13); color: Theme.dim; text: Pal.until }
        Label { id: time; anchors.right: parent.right; anchors.rightMargin: 6; height: parent.height; mono: true; color: Focus.on && !Focus.paused ? Theme.text : Theme.dim; text: Focus.on ? Focus.clock : Focus.work + " min" }
    }
    IconButton {
        id: go
        readonly property bool runs: Focus.on && !Focus.paused
        anchors.right: parent.right
        anchors.rightMargin: 13
        anchors.verticalCenter: parent.verticalCenter
        width: 38
        height: 38
        radius: 19
        idle: Theme.raised
        active: !runs
        icon: runs ? "pause" : "play"
        iconSize: 15
        onClicked: Focus.on ? Focus.pause() : Focus.start()
    }
}
