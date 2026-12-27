import QtQuick
import Quickshell

// The app's own picture, or a drawn one.
Item {
    id: root
    property var node: null
    property int size: 18
    readonly property string picture: node?.isStream ? Quickshell.iconPath(node.properties?.["application.icon-name"] ?? "", true) : ""
    readonly property bool off: node?.audio?.muted ?? false
    width: size
    height: size
    Image {
        anchors.fill: parent
        visible: root.picture !== "" && !root.off
        source: root.picture
        sourceSize.width: root.size * 2
        sourceSize.height: root.size * 2
    }
    Icon {
        anchors.centerIn: parent
        visible: root.picture === "" || root.off
        name: root.off ? (root.node.isSink ? "soundOff" : "micOff") : root.node?.isStream ? (root.node.isSink ? "music" : "mic") : Audio.glyph(root.node)
        size: root.size
    }
}
