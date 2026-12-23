import QtQuick
import QtQuick.Shapes

// Small icons drawn square by square.
Shape {
    id: root
    property string name: ""
    property color color: Theme.ink
    property real unit: 2
    readonly property var drawings: ({
        user: ["...###...", "..#####..", "..#####..", "..#####..", "...###...", ".........", ".#######.", "#########", "#########"],
        lock: ["...###...", "..#...#..", "..#...#..", ".#######.", ".#######.", ".###.###.", ".###.###.", ".#######.", ".#######."],
        go: ["....#....", "....##...", "....###..", "########.", "#########", "########.", "....###..", "....##...", "....#...."],
        next: ["#.....##.", "##....##.", "###...##.", "####..##.", "#####.##.", "####..##.", "###...##.", "##....##.", "#.....##."],
        restart: ["...####.#", "..#...###", ".#....###", "#....####", "#........", "#.......#", ".#.....#.", "..#...#..", "...###..."],
        power: ["....#....", ".#..#..#.", "##..#..##", "#...#...#", "#...#...#", "#.......#", "##.....##", ".##...##.", "..#####.."]
    })
    implicitWidth: 9 * unit
    implicitHeight: 9 * unit
    ShapePath {
        strokeWidth: -1
        fillColor: root.color
        PathSvg {
            path: (root.drawings[root.name] ?? []).map((row, y) => row.split("").map((c, x) =>
                c === "#" ? "M" + x * root.unit + " " + y * root.unit + "h" + root.unit + "v" + root.unit + "h-" + root.unit + "z" : "").join("")).join("")
        }
    }
}
