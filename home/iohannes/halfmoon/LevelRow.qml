import QtQuick

// Icon or name, bar, number.
Item {
    id: root
    property string icon: ""
    property string text: ""
    property real value: 0
    property bool off: false
    property bool thin: false
    property bool wheel: true
    signal moved(real v)
    signal pressed()

    implicitHeight: thin ? 36 : 34

    IconButton {
        visible: root.icon !== ""
        icon: root.icon
        onClicked: root.pressed()
    }
    Label {
        id: name
        visible: root.icon === ""
        width: 78
        height: parent.height
        text: root.text
        elide: Text.ElideRight
        TapHandler { onTapped: root.pressed() }
    }
    Track {
        anchors.left: parent.left
        anchors.leftMargin: root.icon !== "" ? 44 : 88
        anchors.right: number.left
        anchors.rightMargin: 10
        anchors.verticalCenter: parent.verticalCenter
        height: root.thin ? 18 : 34
        value: root.value
        off: root.off
        wheel: root.wheel
        onMoved: v => root.moved(v)
    }
    Label {
        id: number
        anchors.right: parent.right
        width: 44
        height: parent.height
        horizontalAlignment: Text.AlignRight
        mono: true
        text: root.off ? "Off" : Math.round(root.value * 100) + "%"
    }
}
