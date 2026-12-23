import QtQuick
import QtQuick.Shapes

// A box with stepped corners, as if drawn on a coarse grid.
Shape {
    id: root
    property color color: Theme.accent
    property real unit: 4

    // How far each row of the corner steps in, in units.
    readonly property var steps: [3, 1, 1]

    function outline(w, h, u) {
        const p = [];
        const n = steps.length;
        for (let i = 0; i < n; i++)           // top right, going down
            p.push([w - steps[i] * u, i * u], [w - steps[i] * u, (i + 1) * u]);
        p.push([w, n * u]);
        const right = p.slice();
        const lower = right.slice().reverse().map(q => [q[0], h - q[1]]);
        const half = right.concat(lower);
        const other = half.slice().reverse().map(q => [w - q[0], q[1]]);
        return "M" + half.concat(other).map(q => q[0].toFixed(1) + " " + q[1].toFixed(1)).join("L") + "Z";
    }

    ShapePath {
        strokeWidth: -1
        fillColor: root.color
        PathSvg { path: root.width > 0 && root.height > 0 ? root.outline(root.width, root.height, root.unit) : "" }
    }
}
