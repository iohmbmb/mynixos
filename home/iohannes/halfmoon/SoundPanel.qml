import QtQuick

Column {
    id: root
    width: 368
    spacing: 6

    Heading { text: "Output" }
    LevelRow {
        width: parent.width
        icon: Audio.soundMuted ? "soundOff" : Audio.headphones ? "head" : "sound"
        value: Audio.sound
        off: Audio.soundMuted
        onMoved: v => Audio.setSound(v)
        onPressed: Audio.toggleSound()
    }
    Repeater {
        model: Audio.outputs
        ListRow {
            required property var modelData
            width: root.width
            icon: /head|bluez|buds/i.test(Audio.label(modelData) + modelData.name) ? "head" : /hdmi|displayport/i.test(modelData.name) ? "screen" : "speaker"
            text: Audio.label(modelData)
            chosen: modelData === Audio.output
            onClicked: Audio.use(modelData)
        }
    }

    Item { width: 1; height: 4 }
    Heading { text: "Microphone" }
    LevelRow {
        width: parent.width
        icon: Audio.micMuted ? "micOff" : "mic"
        value: Audio.mic
        off: Audio.micMuted
        onMoved: v => Audio.setMic(v)
        onPressed: Audio.toggleMic()
    }

    Item { width: 1; height: 4 }
    Heading { text: "Apps" }
    Repeater {
        model: Audio.apps.slice(0, 6)
        LevelRow {
            required property var modelData
            width: root.width
            thin: true
            text: Audio.appLabel(modelData)
            value: modelData.audio?.volume ?? 0
            off: modelData.audio?.muted ?? false
            onMoved: v => Audio.set(modelData, v)
            onPressed: Audio.flip(modelData)
        }
    }
    Label {
        visible: Audio.apps.length === 0
        text: "Nothing is playing."
        color: Theme.dim
    }
    Item { width: 1; height: 4 }
    TextButton {
        width: parent.width
        text: "Open Mixer"
        onClicked: {
            Ui.close();
            Ui.mixerWindow = true;
        }
    }
}
