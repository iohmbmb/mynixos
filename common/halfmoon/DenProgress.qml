import QtQuick

// How far the next piece of furniture is.
Column {
    id: root
    spacing: 7
    Item {
        width: parent.width
        height: 20
        Label { width: parent.width - count.implicitWidth - 12; elide: Text.ElideRight; font.weight: Font.DemiBold; text: Pal.until }
        Label { id: count; anchors.right: parent.right; font.pixelSize: Theme.px(13); color: Theme.dim; text: Pal.rounds + " finished" }
    }
    Rectangle {
        width: parent.width
        height: 6
        radius: 3
        color: Theme.raised
        Rectangle {
            width: parent.width * Pal.progress
            height: parent.height
            radius: 3
            color: Theme.accent
            Behavior on width { Spring { duration: 420 } }
        }
    }
}
