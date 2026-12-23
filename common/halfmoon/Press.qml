import QtQuick

// A button surface: lights up on hover, dips when pressed.
Rectangle {
    id: press

    property bool active: false
    property bool wheel: false       // only then does it keep the wheel for itself
    property color idle: "transparent"
    readonly property color ink: active ? Theme.ink : Theme.text
    readonly property alias hovered: hover.hovered
    default property alias content: holder.data

    signal clicked()
    signal scrolled(int direction)

    implicitWidth: 34
    implicitHeight: 34
    radius: 10
    color: active ? Theme.accent : hover.hovered ? Qt.lighter(Theme.raised, Qt.colorEqual(idle, Theme.raised) ? 1.2 : 1) : idle
    scale: tap.pressed ? 0.95 : 1

    Behavior on color { ColorAnimation { duration: 120 } }
    Behavior on scale { NumberAnimation { duration: 220; easing.type: Easing.OutBack; easing.overshoot: 3 } }

    Item {
        id: holder
        anchors.fill: parent
    }
    HoverHandler {
        id: hover
        cursorShape: Qt.PointingHandCursor
    }
    TapHandler {
        id: tap
        // Takes the click for itself, so nothing underneath reacts too.
        gesturePolicy: TapHandler.ReleaseWithinBounds
        onTapped: press.clicked()
    }
    Scroll {
        enabled: press.wheel
        onStep: direction => press.scrolled(direction)
    }
}
