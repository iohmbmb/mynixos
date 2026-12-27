import QtQuick
import Quickshell.Services.Pipewire

// Left, right and so on, each with its own level.
Flickable {
    id: root
    property var node: null
    readonly property var volumes: node?.audio?.volumes ?? []
    readonly property var channels: node?.audio?.channels ?? []

    clip: true
    boundsBehavior: Flickable.StopAtBounds
    contentWidth: width
    contentHeight: rows.height + 12

    Flow {
        id: rows
        x: 18
        y: 6
        width: root.width - 36
        spacing: 4
        Repeater {
            model: root.volumes.length
            LevelRow {
                required property int index
                width: Math.floor((rows.width - 4) / 2) - (index % 2 ? 0 : 20)
                thin: true
                wheel: false
                text: root.channels[index] !== undefined ? PwAudioChannel.toString(root.channels[index]) : "Channel " + (index + 1)
                value: root.volumes[index] ?? 0
                onMoved: v => Audio.setChannel(root.node, index, v)
            }
        }
        TextButton {
            height: 32
            size: 13
            text: "Same level on all"
            onClicked: Audio.evenOut(root.node)
        }
    }
}
