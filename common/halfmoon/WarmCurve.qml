import QtQuick
import QtQuick.Shapes
import "lib/warm.js" as Plan

// The evening as a curve, from noon to noon. The dots are when it comes on and
// goes off, the top is how warm it gets.
Rectangle {
    id: root
    readonly property real low: 112
    readonly property real high: low - 94 * Settings.warmth
    readonly property color glow: Qt.rgba(1, 0.92 - 0.41 * Settings.warmth, 0.84 - 0.67 * Settings.warmth, 1)
    readonly property string line: Plan.path(Warm.from, Warm.to, Warm.over, width, low, high)

    implicitHeight: 134

    // The small parts below cannot reach the script themselves.
    function place(m) { return Plan.place(m); }
    function timeAt(at) { return Plan.timeAt(at / width); }
    radius: 14
    color: Theme.deep

    component Small: Label {
        mono: true
        font.pixelSize: Theme.px(12)
        color: Theme.dim
    }
    Repeater {
        model: [1080, 0, 360]
        Item {
            required property int modelData
            x: Math.round(root.width * Plan.place(modelData))
            Rectangle { width: 1; height: root.low; color: Theme.raised }
            Small { x: -width / 2; y: root.low + 4; text: Warm.label(modelData) }
        }
    }
    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeWidth: -1
            fillGradient: LinearGradient {
                x1: 0
                x2: 0
                y1: root.high
                y2: root.low
                GradientStop { position: 0; color: Qt.alpha(root.glow, 0.75) }
                GradientStop { position: 1; color: Qt.alpha(root.glow, 0.12) }
            }
            PathSvg { path: root.line + "Z" }
        }
        ShapePath {
            strokeWidth: 2.5
            strokeColor: root.glow
            fillColor: "transparent"
            joinStyle: ShapePath.RoundJoin
            PathSvg { path: root.line }
        }
    }
    Rectangle {
        x: root.width * Plan.place(Warm.now) - 1
        width: 2
        height: root.low
        color: Qt.alpha(Theme.text, 0.8)
    }

    component Tag: Rectangle {
        id: tag
        property string text: ""
        width: said.implicitWidth + 8
        height: 18
        radius: 4
        color: Theme.deep
        Small { id: said; anchors.centerIn: parent; text: tag.text; color: Theme.text; font.weight: Font.Bold }
    }
    // One handle. The part you can grab is larger than what you see.
    component Grip: MouseArea {
        width: 46
        height: 46
        preventStealing: true
        function where(mouse) { return mapToItem(root, mouse.x, mouse.y); }
    }
    component Dot: Grip {
        id: dot
        property int time: 0
        signal moved(int time)
        x: root.width * root.place(time) - width / 2
        y: root.low - height / 2
        cursorShape: Qt.SizeHorCursor
        onPositionChanged: mouse => moved(root.timeAt(where(mouse).x))
        Rectangle {
            anchors.centerIn: parent
            width: dot.pressed ? 28 : 24
            height: width
            radius: width / 2
            color: Theme.text
            border.width: 3
            border.color: Theme.deep
            Icon { anchors.centerIn: parent; visible: Warm.plan === "sun"; name: "sun"; size: 13; color: Theme.ink }
        }
        Tag {
            x: Math.max(4, Math.min(root.width - width - 4, dot.x + (dot.width - width) / 2)) - dot.x
            y: -10
            text: Warm.label(dot.time)
        }
    }
    // At least an hour, and never across noon.
    function fits(start, end) { return Plan.place(end) - Plan.place(start) >= 1 / 24; }
    Grip {
        x: root.width * (Plan.place(Warm.from) + Plan.place(Warm.to)) / 2 - width / 2
        y: root.high - height / 2
        cursorShape: Qt.SizeVerCursor
        onPositionChanged: mouse => {
            Settings.warmth = Math.max(0.05, Math.min(1, Math.round((root.low - where(mouse).y) / 94 * 100) / 100));
            Warm.trying = Settings.warmth;
        }
        onReleased: Warm.trying = -1
        onCanceled: Warm.trying = -1
        Component.onDestruction: Warm.trying = -1
        Rectangle {
            anchors.centerIn: parent
            width: 46
            height: 12
            radius: 6
            color: Theme.text
            border.width: 3
            border.color: Theme.deep
        }
        Tag {
            anchors.horizontalCenter: parent.horizontalCenter
            y: 32
            text: Math.round(Settings.warmth * 100) + "%"
        }
    }
    Dot { time: Warm.from; onMoved: t => { if (t !== time && root.fits(t, Warm.to)) Warm.set(t, Warm.to); } }
    Dot { time: Warm.to; onMoved: t => { if (t !== time && root.fits(Warm.from, t)) Warm.set(Warm.from, t); } }
}
