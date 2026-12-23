import QtQuick

Rectangle {
    id: root
    property bool on: false
    signal flipped()

    implicitWidth: 46
    implicitHeight: 26
    radius: 13
    color: on ? Theme.accent : Theme.deep
    Behavior on color { ColorAnimation { duration: 150 } }

    Rectangle {
        x: root.on ? 24 : 4
        y: 4
        width: 18
        height: 18
        radius: 9
        color: root.on ? Theme.ink : Theme.dim
        Behavior on x { Spring { duration: 220 } }
    }
    HoverHandler { cursorShape: Qt.PointingHandCursor }
    TapHandler { onTapped: root.flipped() }
}
