import QtQuick

Press {
    id: button
    property string icon: ""
    property string text: ""

    implicitWidth: Math.max(30, row.implicitWidth + 12)
    implicitHeight: 27
    y: 4
    radius: 8

    Row {
        id: row
        anchors.centerIn: parent
        spacing: 6
        Icon {
            anchors.verticalCenter: parent.verticalCenter
            name: button.icon
            color: button.ink
        }
        Label {
            anchors.verticalCenter: parent.verticalCenter
            visible: button.text !== ""
            mono: true
            font.pixelSize: Theme.px(15)
            text: button.text
            color: button.ink
        }
    }
}
