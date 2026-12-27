import QtQuick
import "lib/tone.js" as Curve

// One sound under the graph. Click it to light up its line.
Rectangle {
    id: root
    required property var node
    property bool chosen: false
    readonly property bool off: node.audio?.muted ?? false
    signal pressed()

    implicitHeight: 86
    color: chosen ? Theme.raised : hover.hovered ? Qt.alpha(Theme.raised, 0.4) : "transparent"

    HoverHandler { id: hover }
    TapHandler { onTapped: root.pressed() }
    Rectangle {
        width: parent.width
        height: 2
        color: Theme.accent
        visible: root.chosen
    }
    Row {
        id: title
        anchors.horizontalCenter: parent.horizontalCenter
        y: 10
        height: 20
        spacing: 7
        SoundIcon {
            anchors.verticalCenter: parent.verticalCenter
            node: root.node
            size: 16
        }
        Label {
            anchors.verticalCenter: parent.verticalCenter
            width: Math.min(implicitWidth, root.width - 41)
            text: root.node.isStream ? Audio.appLabel(root.node) : Audio.label(root.node)
            elide: Text.ElideRight
            font.pixelSize: Theme.px(13)
            font.weight: root.chosen ? Font.Bold : Font.Medium
        }
    }
    Track {
        x: 9
        y: 37
        width: parent.width - 18
        height: 14
        color: root.chosen ? Theme.deep : Theme.raised
        wheel: false
        value: root.node.audio?.volume ?? 0
        off: root.off
        onMoved: v => {
            Audio.set(root.node, v);
            root.pressed();
        }
    }
    Meter {
        x: 9
        y: 54
        width: parent.width - 18
        implicitHeight: 3
        color: "transparent"
        node: root.node
        on: Audio.mayHear(root.node)
    }
    Label {
        anchors.horizontalCenter: parent.horizontalCenter
        y: 61
        mono: true
        color: Theme.dim
        font.pixelSize: Theme.px(13)
        text: root.off ? "Off" : Curve.volume(root.node.audio?.volume ?? 0)
    }
}
