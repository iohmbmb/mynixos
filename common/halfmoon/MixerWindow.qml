import QtQuick
import Quickshell

// Every sound in one graph, with the tone on top.
FloatingWindow {
    id: win
    title: "Halfmoon Mixer"
    implicitWidth: Math.max(AppSize.width, minimumSize.width)
    implicitHeight: Math.max(AppSize.height, minimumSize.height)
    minimumSize: Qt.size(700, 430)
    color: Theme.panel
    onVisibleChanged: if (!visible) Ui.mixerWindow = false
    onClosed: Ui.mixerWindow = false

    // The output, other devices an app plays on, the apps, and the microphone.
    readonly property var used: Audio.outputs.filter(o => o !== Audio.output && Audio.apps.some(a => Audio.deviceOf(a) === o))
    readonly property var sounds: [Audio.output].concat(used, Audio.apps, [Audio.input], Audio.listeners).filter(n => n)
    property var last: null            // the one you clicked, which may be gone
    readonly property var picked: sounds.includes(last) ? last : Audio.apps[0] ?? Audio.output
    property bool split: false

    Heading {
        x: 24
        y: 12
        height: 34
        text: "Mixer"
    }
    Row {
        anchors.right: close.left
        anchors.rightMargin: 8
        y: 12
        spacing: 4
        Repeater {
            model: Tone.presets
            TextButton {
                required property string modelData
                height: 34
                idle: "transparent"
                active: Tone.isOn(modelData)
                text: modelData
                onClicked: Tone.use(modelData)
            }
        }
    }
    IconButton {
        id: close
        anchors.right: parent.right
        anchors.rightMargin: 22
        y: 12
        icon: "x"
        iconSize: 15
        onClicked: Ui.mixerWindow = false
    }

    SoundGraph {
        y: 58
        width: parent.width
        height: strip.y - y - 10
        node: Audio.output
        others: win.sounds.filter(n => n !== Audio.output && !Audio.listeners.includes(n) && (n.isStream ? Audio.deviceOf(n) === Audio.output : !n.isSink) || (n === win.picked && n !== Audio.output && !Audio.listeners.includes(n)))
        picked: win.picked
    }

    Item {
        id: strip
        y: route.y - height
        width: parent.width
        // A second row when there are many, as long as the graph keeps its room.
        // Otherwise a part of it shows, and it scrolls.
        height: win.split ? 86 : Math.min(172, Math.ceil(win.sounds.length / cells.columns) * 86, Math.max(110, parent.height - 330))
        Flickable {
            anchors.fill: parent
            visible: !win.split
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            contentWidth: width
            contentHeight: cells.height
            Grid {
                id: cells
                width: strip.width
                columns: Math.max(1, Math.min(win.sounds.length, Math.floor(strip.width / 116)))
                Repeater {
                    model: ScriptModel { values: win.sounds }
                    SoundCell {
                        required property var modelData
                        width: cells.width / cells.columns
                        node: modelData
                        chosen: modelData === win.picked
                        onPressed: win.last = modelData
                    }
                }
            }
        }
        SoundChannels {
            anchors.fill: parent
            visible: win.split
            node: win.split ? win.picked : null
        }
    }
    SoundRoute {
        id: route
        y: parent.height - height
        width: parent.width
        node: win.picked
        split: win.split
        onSplitPressed: win.split = !win.split
    }
}
