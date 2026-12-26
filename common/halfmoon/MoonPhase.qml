import QtQuick
import QtQuick.Shapes
import "lib/news.js" as Paper

// A moon that fills, from 0 to 1.
Item {
    id: root
    property real share: 0
    property real size: 92
    property real shown: share
    Behavior on shown { NumberAnimation { duration: 600; easing.type: Easing.InOutCubic } }

    implicitWidth: size
    implicitHeight: size
    Rectangle { x: size * 0.04; y: x; width: size * 0.92; height: width; radius: width / 2; color: Theme.raised }
    Shape {
        width: 100
        height: 100
        scale: root.size / 100
        transformOrigin: Item.TopLeft
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeColor: "transparent"
            fillColor: Theme.accent
            PathSvg { path: Paper.lit(root.shown) }
        }
    }
}
