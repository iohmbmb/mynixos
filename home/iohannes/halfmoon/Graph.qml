import QtQuick
import QtQuick.Shapes

// A filled line of values from 0 to "peak", newest on the right.
Shape {
    id: root
    property var values: []
    property real peak: 1
    property color color: Theme.second

    preferredRendererType: Shape.CurveRenderer
    readonly property string line: {
        if (values.length < 2)
            return "";
        const step = width / 29;
        const start = width - (values.length - 1) * step;
        return "M" + values.map((v, i) => (start + i * step).toFixed(1) + " " + (height - 2 - (height - 6) * Math.max(0, Math.min(1, v / peak))).toFixed(1)).join("L");
    }

    ShapePath {
        strokeWidth: -1
        fillColor: Qt.alpha(root.color, 0.16)
        PathSvg { path: root.line === "" ? "" : root.line + "L" + root.width + " " + root.height + "L" + (root.width - (root.values.length - 1) * root.width / 29) + " " + root.height + "Z" }
    }
    ShapePath {
        strokeWidth: 2
        strokeColor: root.color
        fillColor: "transparent"
        joinStyle: ShapePath.RoundJoin
        PathSvg { path: root.line }
    }
}
