import QtQuick

Rectangle {
    id: chip
    property string icon: ""
    property string text: ""
    width: row.implicitWidth + 36
    height: 46
    radius: 23
    color: Qt.alpha(Theme.panel, 0.72)
    Row {
        id: row
        anchors.centerIn: parent
        spacing: 9
        Icon { anchors.verticalCenter: parent.verticalCenter; name: chip.icon; size: 19 }
        Label { anchors.verticalCenter: parent.verticalCenter; text: chip.text; font.pixelSize: Theme.px(15); font.weight: Font.DemiBold }
    }
}
