import QtQuick
import Quickshell.Widgets

// The picture of a notification, its app's icon, or a plain one.
Item {
    id: root
    property var note: null
    property real size: 36
    width: size
    height: size
    ClippingRectangle {
        anchors.fill: parent
        radius: 9
        color: "transparent"
        visible: art.status === Image.Ready
        Image {
            id: art
            anchors.fill: parent
            source: Notifs.picture(root.note)
            asynchronous: true
            fillMode: Image.PreserveAspectCrop
            sourceSize.width: 96
            sourceSize.height: 96
        }
    }
    readonly property string icon: root.note?.run ? root.note.icon || "bell" : "bell"
    readonly property bool mascot: icon.startsWith("mascot")
    Mascot {
        anchors.centerIn: parent
        visible: root.mascot
        pose: "mini"
        size: root.size
        still: true
        mood: root.mascot ? root.icon.split(" ")[1] : "ready"
    }
    Icon {
        anchors.centerIn: parent
        visible: art.status !== Image.Ready && !root.mascot
        name: root.icon
        size: 20
        color: Theme.accent
    }
}
