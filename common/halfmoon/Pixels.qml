import QtQuick

// A drawing made of rectangles, see lib/den.js.
Repeater {
    id: pixels
    property var cells: []
    property real cell: 1
    model: cells
    Rectangle {
        required property var modelData
        x: modelData.x * pixels.cell
        y: modelData.y * pixels.cell
        width: modelData.w * pixels.cell
        height: modelData.h * pixels.cell
        antialiasing: false
        color: modelData.c
    }
}
