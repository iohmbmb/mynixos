import QtQuick

Press {
    id: row
    property string icon: ""
    property string text: ""
    property string note: ""
    property bool chosen: false

    implicitHeight: 38
    idle: chosen ? Theme.raised : "transparent"

    Icon {
        x: 12
        anchors.verticalCenter: parent.verticalCenter
        name: row.icon
    }
    Label {
        anchors.left: parent.left
        anchors.leftMargin: 40
        anchors.right: side.left
        anchors.rightMargin: 10
        anchors.verticalCenter: parent.verticalCenter
        text: row.text
        font.weight: row.chosen ? Font.Bold : Font.Medium
        elide: Text.ElideRight
    }
    Label {
        id: side
        anchors.right: parent.right
        anchors.rightMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        text: row.note
        font.pixelSize: Theme.px(13)
        color: Theme.dim
    }

    // Where files may be dropped on this row, if anywhere.
    property string folder: ""
    signal received(var drop)
    DropArea {
        id: drops
        anchors.fill: parent
        enabled: row.folder !== ""
        onEntered: drag => { if (!drag.hasUrls) drag.accepted = false; }
        onDropped: drop => row.received(drop)
    }
    border.width: drops.containsDrag ? 2 : 0
    border.color: Theme.accent
}
