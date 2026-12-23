import QtQuick

Rectangle {
    default property alias content: row.data
    property real padding: 5

    implicitWidth: row.implicitWidth + padding * 2
    implicitHeight: Theme.pillHeight
    radius: 12
    color: Theme.pill

    Row {
        id: row
        x: parent.padding
        height: parent.height
    }
}
