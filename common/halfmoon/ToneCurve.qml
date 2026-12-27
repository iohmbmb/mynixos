import QtQuick
import QtQuick.Shapes
import "lib/tone.js" as Curve

// The tone, drawn over the sounds. Drag a dot up or down, double-click it for 0.
Item {
    id: root

    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeWidth: 1
            strokeColor: Qt.alpha(Theme.second, 0.7)
            strokeStyle: ShapePath.DashLine
            dashPattern: [4, 5]
            fillColor: "transparent"
            PathSvg { path: "M0 " + root.height * Curve.lift(0) + "L" + root.width + " " + root.height * Curve.lift(0) }
        }
        ShapePath {
            strokeWidth: 3
            strokeColor: Theme.second
            fillColor: "transparent"
            joinStyle: ShapePath.RoundJoin
            PathSvg { path: Curve.line(Tone.line, root.width, root.height) }
        }
    }

    Repeater {
        model: Curve.NOTES
        Rectangle {
            id: knob
            required property int index
            required property real modelData
            readonly property int gain: Tone.knobs[index]
            x: root.width * Curve.place(modelData) - width / 2
            y: root.height * Curve.lift(gain) - height / 2
            width: drag.which === index ? 26 : 20
            height: width
            radius: width / 2
            color: Theme.deep
            Rectangle {
                anchors.centerIn: parent
                width: parent.width - 6
                height: width
                radius: width / 2
                color: Theme.second
            }
            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                // Below the dot where there is no room above.
                y: knob.y < 22 ? knob.height + 1 : -height - 1
                width: number.implicitWidth + 6
                height: 17
                radius: 4
                color: Theme.deep
                Label {
                    id: number
                    anchors.centerIn: parent
                    text: Curve.signed(knob.gain)
                    mono: true
                    color: Theme.second
                    font.pixelSize: Theme.px(12)
                    font.weight: Font.Bold
                }
            }
        }
    }

    MouseArea {
        id: drag
        property int which: -1
        property real from: 0
        property real start: 0
        property bool going: false
        anchors.fill: parent
        preventStealing: true
        cursorShape: Qt.SizeVerCursor
        function nearest(at) {
            const far = Curve.NOTES.map(n => Math.abs(root.width * Curve.place(n) - at));
            return far.indexOf(Math.min(...far));
        }
        onPressed: mouse => {
            which = nearest(mouse.x);
            from = mouse.y;
            start = Tone.knobs[which];
            going = false;
        }
        onPositionChanged: mouse => {
            if (which < 0 || (!going && Math.abs(mouse.y - from) < 4))
                return;
            going = true;
            Tone.put(which, start - (mouse.y - from) / root.height / (Curve.lift(0) - Curve.lift(1)));
        }
        onReleased: which = -1
        onCanceled: which = -1
        onDoubleClicked: mouse => Tone.put(nearest(mouse.x), 0)
    }
}
