import QtQuick
import Quickshell
import Quickshell.Services.Pipewire

// One device or one app: mute, level, and what opens underneath.
Rectangle {
    id: root
    required property var node
    readonly property bool app: node.isStream
    readonly property bool chosen: node === Audio.output || node === Audio.input
    readonly property var devices: node.isSink ? Audio.outputs : Audio.inputs
    readonly property var device: app ? Audio.deviceOf(node) : null
    readonly property var volumes: node.audio?.volumes ?? []
    readonly property var channels: node.audio?.channels ?? []
    readonly property string picture: app ? Quickshell.iconPath(node.properties?.["application.icon-name"] ?? "", true) : ""
    readonly property string song: app ? node.properties?.["media.name"] ?? "" : ""
    property string open: ""          // "channels", "devices" or closed

    height: body.implicitHeight + 28
    radius: 14
    color: Theme.deep

    Column {
        id: body
        x: 14
        y: 14
        width: parent.width - 28
        spacing: 10

        Item {
            width: parent.width
            height: 36
            Icon {
                x: 8
                anchors.verticalCenter: parent.verticalCenter
                visible: root.picture === ""
                name: root.app ? (root.node.isSink ? "music" : "mic") : Audio.glyph(root.node)
                size: 20
                color: root.chosen ? Theme.accent : Theme.text
            }
            Image {
                x: 4
                anchors.verticalCenter: parent.verticalCenter
                width: 28
                height: 28
                visible: root.picture !== ""
                source: root.picture
                sourceSize.width: 56
                sourceSize.height: 56
            }
            Label {
                x: 44
                y: root.song !== "" ? 0 : 8
                width: buttons.x - x - 10
                text: root.app ? Audio.appLabel(root.node) : Audio.label(root.node)
                font.weight: Font.Bold
                elide: Text.ElideRight
            }
            Label {
                x: 44
                y: 19
                width: buttons.x - x - 10
                visible: root.song !== ""
                text: root.song
                font.pixelSize: Theme.px(13)
                color: Theme.dim
                elide: Text.ElideRight
            }
            Row {
                id: buttons
                anchors.right: parent.right
                spacing: 6
                TextButton {
                    visible: root.volumes.length > 1
                    height: 34
                    size: 13
                    idle: root.open === "channels" ? Theme.raised : "transparent"
                    text: "Channels"
                    onClicked: root.open = root.open === "channels" ? "" : "channels"
                }
                TextButton {
                    visible: !root.app
                    height: 34
                    size: 13
                    active: root.chosen
                    text: root.chosen ? "In use" : "Use"
                    onClicked: Audio.use(root.node)
                }
            }
        }

        LevelRow {
            width: parent.width
            wheel: false
            icon: root.node.isSink ? (root.node.audio?.muted ? "soundOff" : "sound") : (root.node.audio?.muted ? "micOff" : "mic")
            value: root.node.audio?.volume ?? 0
            off: root.node.audio?.muted ?? false
            onMoved: v => Audio.set(root.node, v)
            onPressed: Audio.flip(root.node)
        }
        Meter {
            x: 44
            width: parent.width - 98
            node: root.node
            // Listening to a Bluetooth microphone would drop the headset to call quality.
            on: root.node.isSink || !/bluez/i.test(root.node.name + " " + (root.device?.name ?? ""))
        }

        Repeater {
            model: root.open === "channels" ? root.volumes.length : 0
            LevelRow {
                required property int index
                width: body.width
                thin: true
                wheel: false
                text: root.channels[index] !== undefined ? PwAudioChannel.toString(root.channels[index]) : "Channel " + (index + 1)
                value: root.volumes[index] ?? 0
                onMoved: v => Audio.setChannel(root.node, index, v)
            }
        }
        TextButton {
            visible: root.open === "channels"
            height: 32
            size: 13
            text: "Same level on all"
            onClicked: Audio.evenOut(root.node)
        }

        ListRow {
            visible: root.app
            width: body.width
            icon: Audio.glyph(root.device ?? (root.node.isSink ? Audio.output : Audio.input))
            text: root.device ? Audio.label(root.device) : "Not connected"
            note: root.open === "devices" ? "Close" : "Change"
            onClicked: root.open = root.open === "devices" ? "" : "devices"
        }
        Repeater {
            model: root.app && root.open === "devices" ? root.devices : []
            ListRow {
                required property var modelData
                width: body.width
                icon: Audio.glyph(modelData)
                text: Audio.label(modelData)
                chosen: modelData === root.device
                onClicked: {
                    Audio.send(root.node, modelData);
                    root.open = "";
                }
            }
        }
        ListRow {
            visible: root.app && root.open === "devices"
            width: body.width
            icon: "restart"
            text: "Follow the default"
            onClicked: {
                Audio.send(root.node, null);
                root.open = "";
            }
        }
    }
}
