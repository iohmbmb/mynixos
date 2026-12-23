import QtQuick
import QtQuick.Shapes

Item {
    id: root
    property string text: ""
    property string note: ""
    property real value: 0

    implicitWidth: 91
    implicitHeight: 114

    Shape {
        id: ring
        anchors.horizontalCenter: parent.horizontalCenter
        width: 72
        height: 72
        preferredRendererType: Shape.CurveRenderer
        property real shown: Math.max(0, Math.min(1, root.value))
        Behavior on shown { Spring { duration: 420 } }

        ShapePath {
            strokeWidth: 7
            strokeColor: Theme.deep
            fillColor: "transparent"
            PathAngleArc { centerX: 36; centerY: 36; radiusX: 31; radiusY: 31; startAngle: 0; sweepAngle: 360 }
        }
        ShapePath {
            strokeWidth: 7
            strokeColor: root.value > 0.7 ? Theme.accent : Theme.second
            fillColor: "transparent"
            capStyle: ShapePath.RoundCap
            PathAngleArc { centerX: 36; centerY: 36; radiusX: 31; radiusY: 31; startAngle: -90; sweepAngle: 360 * ring.shown }
        }
        Label {
            anchors.centerIn: parent
            mono: true
            font.pixelSize: Theme.px(15)
            font.weight: Font.DemiBold
            text: Math.round(root.value * 100) + "%"
        }
    }
    Label {
        anchors.horizontalCenter: parent.horizontalCenter
        y: 77
        font.pixelSize: Theme.px(13)
        text: root.text
    }
    Label {
        anchors.horizontalCenter: parent.horizontalCenter
        y: 96
        mono: true
        font.pixelSize: Theme.px(12)
        text: root.note
        color: Theme.dim
    }
}
