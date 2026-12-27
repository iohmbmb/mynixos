import QtQuick
import QtQuick.Shapes
import Quickshell.Widgets
import "lib/hill.js" as Hill

// A walk over the hill, in the control centre. Click it to go into the den. Before
// a round, drag along it to choose how long that lasts: the way Nival will walk.
ClippingRectangle {
    id: root
    signal opened()

    readonly property bool working: Focus.on && !Focus.resting
    readonly property bool runs: Focus.on && !Focus.paused
    readonly property real goal: Hill.spot(Focus.work)
    readonly property real over: working ? 1 - Focus.seconds * 1000 / Focus.length("work", Focus.round) : 1
    property real at: Hill.along(Focus.work, over)
    Behavior on at { NumberAnimation { duration: hand.going ? 90 : 500; easing.type: Easing.OutCubic } }

    height: Hill.HIGH
    radius: 14
    color: Theme.deep

    component Line: ShapePath {
        fillColor: "transparent"
        capStyle: ShapePath.RoundCap
        joinStyle: ShapePath.RoundJoin
    }
    Shape {
        width: root.width
        height: root.height
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeWidth: -1
            fillColor: Qt.alpha(Theme.accent, 0.12)
            PathSvg { path: Hill.path(0, 1, root.width) + "L" + root.width + " " + root.height + "L0 " + root.height + "Z" }
        }
        Line {
            strokeWidth: 1.5
            strokeColor: Qt.alpha(Theme.dim, 0.5)
            PathSvg { path: Hill.path(0, 1, root.width) }
        }
        Line {
            strokeWidth: 3
            strokeColor: Theme.accent
            PathSvg { path: Hill.path(0, root.at, root.width) }
        }
    }
    Rectangle {
        visible: root.working
        x: root.width * root.goal - 5
        y: Hill.ground(root.goal) - 5
        width: 10
        height: 10
        radius: 5
        color: Theme.accent
    }
    // Without Nival, a dot walks.
    Rectangle {
        visible: !walker.visible
        x: root.width * root.at - 8
        y: Hill.ground(root.at) - 8
        width: 16
        height: 16
        radius: 8
        color: Theme.text
    }
    Mascot {
        id: walker
        visible: Settings.mascot !== "none"
        size: 32
        pose: Focus.paused || Focus.resting ? "full" : root.working || hand.going ? "walk" : "stand"
        mood: Focus.mood
        way: root.working ? 1 : hand.going ? hand.way : 0
        x: Math.round(root.width * root.at - width / 2)
        y: Math.round(Hill.ground(root.at) - height + 2 * cell)
    }

    MouseArea {
        id: hand
        property real from: 0
        property bool going: false
        property int way: 1
        anchors.fill: parent
        preventStealing: true
        cursorShape: Focus.on ? Qt.PointingHandCursor : Qt.SizeHorCursor
        onPressed: mouse => from = mouse.x
        onPositionChanged: mouse => {
            if (Focus.on || (!going && Math.abs(mouse.x - from) < 6))
                return;
            going = true;
            const minutes = Hill.minutesAt(mouse.x / width);
            if (minutes === Focus.work)
                return;
            way = minutes > Focus.work ? 1 : -1;
            Focus.set({ work: minutes });
        }
        onReleased: {
            if (!going)
                root.opened();
            going = false;
        }
        onCanceled: going = false
    }
    Row {
        x: 14
        y: 8
        height: 24
        spacing: 10
        Label { height: parent.height; font.weight: Font.Bold; text: !Focus.on ? "The den" : Focus.resting ? "Break" : "Round " + Focus.round }
        Label { height: parent.height; mono: true; color: root.runs ? Theme.text : Theme.dim; text: Focus.on ? Focus.clock : Focus.work + " min" }
    }
    IconButton {
        anchors.right: parent.right
        anchors.rightMargin: 10
        y: 10
        width: 36
        height: 36
        radius: 18
        idle: Theme.raised
        active: !root.runs
        icon: root.runs ? "pause" : "play"
        iconSize: 15
        onClicked: Focus.on ? Focus.pause() : Focus.start()
    }
}
