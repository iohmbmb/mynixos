import QtQuick
import QtQuick.Shapes
import Quickshell.Io
import "lib/tone.js" as Curve

// One sound as a moving line, low notes on the left. It listens only while it
// is on screen, through the small helper scripts/hear.c.
Item {
    id: root
    required property var node
    property bool filled: false        // the output: a shape, with a line for its recent peaks
    property bool strong: false        // the one you picked
    readonly property string serial: String(node?.properties?.["object.serial"] ?? "")
    property var heights: []
    property var peaks: []

    visible: heights.length > 0 && !(node?.audio?.muted ?? false)

    function hear(said) {
        const next = said.split(" ").map(v => Curve.drop(-v / 10));
        if (filled)
            peaks = next.map((v, i) => Math.min(v, (peaks[i] ?? 1) + 0.006));
        heights = next;
    }
    Process {
        running: root.serial !== "" && Audio.mayHear(root.node)
        command: ["halfmoon-hear", root.serial, root.node?.isSink && !root.node?.isStream ? "output" : "other"]
        stdout: SplitParser { onRead: said => root.hear(said) }
        onExited: root.heights = []
    }

    readonly property string line: visible ? Curve.line(heights, width, height) : ""
    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeWidth: -1
            fillColor: root.filled || root.strong ? Qt.alpha(Theme.accent, root.filled ? 0.3 : 0.2) : "transparent"
            PathSvg { path: root.line !== "" && (root.filled || root.strong) ? root.line + "L" + root.width + " " + root.height + "L0 " + root.height + "Z" : "" }
        }
        ShapePath {
            strokeWidth: root.strong ? 3 : 1.5
            strokeColor: root.strong ? Theme.accent : root.filled ? "transparent" : Qt.alpha(Theme.dim, 0.65)
            fillColor: "transparent"
            joinStyle: ShapePath.RoundJoin
            PathSvg { path: root.line }
        }
        ShapePath {
            strokeWidth: 1.5
            strokeColor: Qt.alpha(Theme.text, 0.55)
            fillColor: "transparent"
            joinStyle: ShapePath.RoundJoin
            PathSvg { path: root.filled && root.line !== "" ? Curve.line(root.peaks, root.width, root.height) : "" }
        }
    }
}
