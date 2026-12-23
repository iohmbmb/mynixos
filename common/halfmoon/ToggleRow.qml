import QtQuick

Item {
    id: root
    property string text: ""
    property bool on: false
    signal flipped()

    implicitHeight: 26
    Heading {
        anchors.verticalCenter: parent.verticalCenter
        text: root.text
    }
    Toggle {
        anchors.right: parent.right
        on: root.on
        onFlipped: root.flipped()
    }
}
