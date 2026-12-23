import QtQuick
import QtQuick.Shapes

// The round lock: one piece of the ring lights up for each character.
Item {
    id: root

    // Anything with typed, busy, wrong, opening, message and submit().
    required property var lock
    property bool shown: true
    readonly property int filled: Math.min(24, lock.typed.length)

    width: 414
    height: 414
    transform: Translate { x: shake.offset }
    scale: root.lock.opening ? 2.2 : root.shown ? 1 : 1.5
    opacity: root.lock.opening ? 0 : root.shown ? 1 : 0
    Behavior on scale { Spring { duration: 480 } }
    Behavior on opacity { NumberAnimation { duration: 240 } }

    SequentialAnimation {
        id: shake
        property real offset: 0
        running: root.lock.wrong
        NumberAnimation { target: shake; property: "offset"; to: -14; duration: 70 }
        NumberAnimation { target: shake; property: "offset"; to: 11; duration: 90 }
        NumberAnimation { target: shake; property: "offset"; to: -7; duration: 90 }
        NumberAnimation { target: shake; property: "offset"; to: 0; duration: 90 }
    }

    Rectangle {
        anchors.fill: parent
        radius: width / 2
        color: Qt.alpha(Theme.panel, 0.72)
    }

    // One piece of the ring for each character.
    Item {
        id: ring
        anchors.fill: parent
        RotationAnimation on rotation {
            running: root.lock.busy
            from: 0
            to: 360
            duration: 1000
            loops: Animation.Infinite
            onStopped: ring.rotation = 0
        }
        Repeater {
            model: 24
            Shape {
                id: piece
                required property int index
                readonly property bool lit: index < root.filled
                anchors.fill: parent
                preferredRendererType: Shape.CurveRenderer
                ShapePath {
                    fillColor: "transparent"
                    capStyle: ShapePath.FlatCap
                    strokeWidth: piece.lit ? 9 : 5
                    strokeColor: root.lock.wrong ? Theme.warn : piece.lit ? Theme.accent : Theme.raised
                    Behavior on strokeWidth { Spring { duration: 240 } }
                    Behavior on strokeColor { ColorAnimation { duration: 140 } }
                    PathAngleArc {
                        centerX: 207
                        centerY: 207
                        radiusX: 194
                        radiusY: 194
                        startAngle: -90 + piece.index * 15 + 2.8
                        sweepAngle: 9.4
                    }
                }
            }
        }
    }

    LockClock {
        anchors.horizontalCenter: parent.horizontalCenter
        y: root.filled > 0 || root.lock.busy ? 74 : 92
        Behavior on y { Spring { duration: 300 } }
    }

    Item {
        y: 246
        width: parent.width
        height: 40
        Row {
            anchors.centerIn: parent
            spacing: 9
            visible: root.filled > 0 && !root.lock.busy
            Repeater {
                model: Math.min(14, root.filled)
                Rectangle {
                    id: bead
                    width: 11
                    height: 11
                    radius: 5.5
                    color: Theme.accent
                    NumberAnimation on scale { from: 0; to: 1; duration: 200; easing.type: Easing.OutBack }
                }
            }
        }
        Label {
            anchors.centerIn: parent
            visible: root.filled === 0 || root.lock.busy
            font.pixelSize: Theme.px(15)
            font.weight: Font.DemiBold
            text: root.lock.busy ? "Checking" : root.lock.message !== "" ? root.lock.message : "Type your password"
            color: root.lock.wrong ? Theme.warn : Theme.dim
        }
    }
    IconButton {
        anchors.horizontalCenter: parent.horizontalCenter
        y: 306
        width: 52
        height: 52
        radius: 26
        active: root.filled > 0
        icon: root.filled > 0 ? "send" : "lock"
        iconSize: 20
        onClicked: root.lock.submit()
    }
}
