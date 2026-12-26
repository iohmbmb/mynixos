import QtQuick

// A newspaper in Nival's pixels. "wide" is the open one it reads.
Item {
    id: root
    property real cell: 2
    property bool wide: false
    width: (wide ? 19 : 16) * cell
    height: (wide ? 11 : 13) * cell
    Repeater {
        model: root.wide
            ? [["#F4F1E6", 1, 0, 17, 10], ["#C9C4B2", 1, 10, 17, 1], ["#C9C4B2", 9, 0, 1, 10], ["#2B2F3A", 2, 2, 6, 1], ["#8E8A7C", 2, 4, 6, 1], ["#8E8A7C", 2, 6, 6, 1], ["#8E8A7C", 2, 8, 4, 1], ["#8E8A7C", 11, 2, 6, 4], ["#8E8A7C", 11, 7, 6, 1], ["#C4DFEC", 0, 5, 2, 2], ["#C4DFEC", 17, 5, 2, 2]]
            : [["#F4F1E6", 0, 0, 16, 12], ["#C9C4B2", 0, 12, 16, 1], ["#2B2F3A", 2, 2, 12, 2], ["#8E8A7C", 2, 6, 5, 4], ["#8E8A7C", 9, 6, 5, 1], ["#8E8A7C", 9, 8, 5, 1], ["#8E8A7C", 9, 10, 4, 1]]
        Rectangle {
            required property var modelData
            x: modelData[1] * root.cell
            y: modelData[2] * root.cell
            width: modelData[3] * root.cell
            height: modelData[4] * root.cell
            antialiasing: false
            color: modelData[0]
        }
    }
}
