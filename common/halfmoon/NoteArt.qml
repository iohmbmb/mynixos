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
    Icon {
        anchors.centerIn: parent
        visible: art.status !== Image.Ready
        name: root.note?.run ? root.note.icon || "bell" : "bell"
        size: 20
        color: Theme.accent
    }
}
