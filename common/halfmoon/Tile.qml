import QtQuick

// Icon above a word. Used for switches, power and battery modes.
Press {
    id: tile
    property string icon: ""
    property string text: ""
    implicitHeight: 62
    radius: 12
    idle: Theme.raised
    Column {
        anchors.centerIn: parent
        spacing: 5
        Icon {
            anchors.horizontalCenter: parent.horizontalCenter
            name: tile.icon
            size: 19
            color: tile.ink
        }
        Label {
            anchors.horizontalCenter: parent.horizontalCenter
            text: tile.text
            font.pixelSize: Theme.px(13)
            color: tile.ink
        }
    }
}
