import QtQuick

// The draggable bar.
Rectangle {
    id: root
    property real value: 0
    property bool off: false
    property bool wheel: true     // off where the page itself scrolls
    signal moved(real v)

    implicitHeight: 34
    radius: Math.min(10, height / 2)
    color: Theme.deep

    Rectangle {
        height: parent.height
        width: root.off ? 0 : parent.width * Math.max(0, Math.min(1, root.value))
        radius: Math.min(root.radius, width / 2)
        color: Theme.accent
        Behavior on width { NumberAnimation { duration: 90; easing.type: Easing.OutCubic } }
    }
    HoverHandler { cursorShape: Qt.SizeHorCursor }
    PointHandler {
        id: drag
        acceptedButtons: Qt.LeftButton
        function apply() {
            if (active)
                root.moved(Math.max(0, Math.min(1, point.position.x / root.width)));
        }
        onActiveChanged: apply()
        onPointChanged: apply()
    }
    Scroll {
        enabled: root.wheel
        onStep: direction => root.moved(Math.max(0, Math.min(1, root.value + direction * 0.05)))
    }
}
