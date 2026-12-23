import QtQuick

// An icon with its name beside it.
Press {
    id: button
    property string icon: ""
    property string text: ""
    property int size: 14
    property color tone: ink

    implicitWidth: pair.implicitWidth + 26
    implicitHeight: 38
    radius: 11
    idle: Theme.raised
    Row {
        id: pair
        anchors.centerIn: parent
        spacing: 8
        Icon {
            anchors.verticalCenter: parent.verticalCenter
            name: button.icon
            size: button.size + 2
            color: button.tone
        }
        Label {
            anchors.verticalCenter: parent.verticalCenter
            text: button.text
            color: button.tone
            font.pixelSize: Theme.px(button.size)
            font.weight: Font.DemiBold
        }
    }
}
