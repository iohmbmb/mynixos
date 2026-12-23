import QtQuick

Rectangle {
    id: root
    property var event: ({ title: "", time: "", calendar: "Mine" })

    implicitHeight: 50
    radius: 10
    color: Theme.deep
    Label {
        x: 12
        y: 8
        mono: true
        font.pixelSize: Theme.px(13)
        text: root.event.time
        color: Theme.dim
    }
    Label {
        x: 94
        y: 7
        width: parent.width - x - 10
        text: root.event.title
        font.weight: Font.DemiBold
        elide: Text.ElideRight
    }
    Rectangle {
        x: 94
        y: 33
        width: 8
        height: 8
        radius: 4
        color: Agenda.colour(root.event.calendar)
    }
    Label {
        x: 108
        y: 27
        font.pixelSize: Theme.px(13)
        text: root.event.calendar
    }
}
