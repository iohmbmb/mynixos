import QtQuick

// The picked sound: mute, name, and which device it goes to or comes from.
Rectangle {
    id: root
    property var node: null
    property bool split: false         // its channels are shown
    readonly property bool app: node?.isStream ?? false
    readonly property var devices: !node ? [] : node.isSink ? Audio.outputs : Audio.inputs
    readonly property var device: !node ? null : app ? Audio.deviceOf(node) : node
    readonly property var usual: !node ? null : node.isSink ? Audio.output : Audio.input
    signal splitPressed()

    implicitHeight: 56
    color: Theme.deep

    Press {
        id: mute
        x: 14
        anchors.verticalCenter: parent.verticalCenter
        onClicked: Audio.flip(root.node)
        SoundIcon {
            anchors.centerIn: parent
            node: root.node
        }
    }
    Column {
        anchors.left: mute.right
        anchors.leftMargin: 10
        anchors.right: list.left
        anchors.rightMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        Label {
            width: parent.width
            text: !root.node ? "" : root.app ? Audio.appLabel(root.node) : Audio.label(root.node)
            font.weight: Font.Bold
            elide: Text.ElideRight
        }
        Label {
            width: parent.width
            visible: text !== ""
            text: root.app ? root.node.properties?.["media.name"] ?? "" : ""
            font.pixelSize: Theme.px(13)
            color: Theme.dim
            elide: Text.ElideRight
        }
    }
    Flickable {
        id: list
        anchors.right: more.left
        anchors.rightMargin: 8
        width: Math.min(buttons.width, root.width * 0.62)
        height: parent.height
        contentWidth: buttons.width
        contentHeight: height
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        Row {
            id: buttons
            height: parent.height
            spacing: 6
            Repeater {
                model: root.devices
                Press {
                    id: choice
                    required property var modelData
                    anchors.verticalCenter: parent.verticalCenter
                    width: Math.min(implicitWidth, 170)
                    implicitWidth: 44 + label.implicitWidth
                    active: modelData === root.device
                    // An app sent to the usual device simply follows it again.
                    onClicked: root.app ? Audio.send(root.node, modelData === root.usual ? null : modelData) : Audio.use(modelData)
                    Icon {
                        x: 12
                        anchors.verticalCenter: parent.verticalCenter
                        name: Audio.glyph(choice.modelData)
                        size: 16
                        color: choice.ink
                    }
                    Label {
                        id: label
                        x: 34
                        width: parent.width - 44
                        height: parent.height
                        text: Audio.label(choice.modelData)
                        color: choice.ink
                        font.pixelSize: Theme.px(13)
                        font.weight: Font.DemiBold
                        elide: Text.ElideRight
                    }
                }
            }
        }
    }
    TextButton {
        id: more
        anchors.right: parent.right
        anchors.rightMargin: visible ? 14 : 6
        anchors.verticalCenter: parent.verticalCenter
        visible: (root.node?.audio?.volumes?.length ?? 0) > 1
        width: visible ? implicitWidth : 0
        height: 34
        size: 13
        active: root.split
        idle: "transparent"
        text: "Channels"
        onClicked: root.splitPressed()
    }
}
