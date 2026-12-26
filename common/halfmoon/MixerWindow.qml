import QtQuick
import Quickshell

// Every device and every app that makes or records sound.
FloatingWindow {
    id: win
    title: "Halfmoon Mixer"
    implicitWidth: Math.max(AppSize.width, minimumSize.width)
    implicitHeight: Math.max(AppSize.height, minimumSize.height)
    minimumSize: Qt.size(700, 360)
    color: Theme.panel
    onVisibleChanged: if (!visible) Ui.mixerWindow = false
    onClosed: Ui.mixerWindow = false

    Heading {
        x: 24
        y: 12
        height: 34
        text: "Mixer"
    }
    IconButton {
        anchors.right: parent.right
        anchors.rightMargin: 22
        y: 12
        icon: "x"
        iconSize: 15
        onClicked: Ui.mixerWindow = false
    }

    Row {
        id: sides
        x: 22
        y: 56
        width: parent.width - 44
        height: parent.height - y
        spacing: 16

        MixerSide {
            width: (sides.width - 16) / 2
            height: parent.height
            first: "Outputs"
            firstNodes: Audio.outputs
            firstEmpty: "No output found."
            second: "Inputs"
            secondNodes: Audio.inputs
            secondEmpty: "No microphone found."
        }
        MixerSide {
            width: (sides.width - 16) / 2
            height: parent.height
            first: "Playing"
            firstNodes: Audio.apps
            firstEmpty: "Nothing is playing. Apps appear here when they make sound."
            second: "Recording"
            secondNodes: Audio.listeners
            secondEmpty: "No app is using a microphone."
        }
    }
}
