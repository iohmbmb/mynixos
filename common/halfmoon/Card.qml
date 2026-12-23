import QtQuick

// An icon, two lines and a button.
Rectangle {
    id: root
    property string icon: ""
    property string title: ""
    property string note: ""
    property string button: ""
    signal pressed()

    implicitHeight: 62
    radius: 12
    color: Theme.deep
    Icon {
        x: 14
        anchors.verticalCenter: parent.verticalCenter
        name: root.icon
        size: 22
    }
    Label {
        x: 48
        y: 11
        width: (action.visible ? action.x : root.width) - x - 10
        text: root.title
        font.weight: Font.Bold
        elide: Text.ElideRight
    }
    Label {
        x: 48
        y: 32
        width: (action.visible ? action.x : root.width) - x - 10
        text: root.note
        font.pixelSize: Theme.px(13)
        color: Theme.dim
        elide: Text.ElideRight
    }
    TextButton {
        id: action
        visible: root.button !== ""
        anchors.right: parent.right
        anchors.rightMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        height: 34
        text: root.button
        onClicked: root.pressed()
    }
}
