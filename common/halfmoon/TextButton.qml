import QtQuick

Press {
    id: button
    property string text: ""
    property int size: 14
    implicitWidth: label.implicitWidth + 28
    implicitHeight: 36
    idle: Theme.raised
    Label {
        id: label
        anchors.centerIn: parent
        text: button.text
        color: button.ink
        font.pixelSize: Theme.px(button.size)
        font.weight: Font.DemiBold
    }
}
