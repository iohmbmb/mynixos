import QtQuick

Press {
    id: button
    property string icon: ""
    property real iconSize: 18
    Icon {
        anchors.centerIn: parent
        name: button.icon
        size: button.iconSize
        color: button.ink
    }
}
