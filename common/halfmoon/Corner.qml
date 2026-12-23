import QtQuick
import QtQuick.Shapes

// The inverted corner that melts a panel into the edge of the screen.
// "at" names the corner that stays filled.
Item {
    id: root
    property string at: "topLeft"
    property real size: 20
    property color color: Theme.panel

    width: size
    height: size

    Shape {
        width: root.size
        height: root.size
        preferredRendererType: Shape.CurveRenderer
        transformOrigin: Item.Center
        rotation: ({ topLeft: 0, topRight: 90, bottomRight: 180, bottomLeft: 270 })[root.at]

        ShapePath {
            strokeWidth: -1
            fillColor: root.color
            startX: 0
            startY: 0
            PathLine { x: root.size; y: 0 }
            PathArc {
                x: 0
                y: root.size
                radiusX: root.size
                radiusY: root.size
                direction: PathArc.Counterclockwise
            }
            PathLine { x: 0; y: 0 }
        }
    }
}
