import QtQuick

// One event. Your own ones open in the editor.
Press {
    id: root
    property var event: ({ title: "", time: "", calendar: "", own: false, id: "", shade: -1, minutes: -1, often: "", note: "" })
    signal changed()

    implicitHeight: page.implicitHeight + 16
    radius: 10
    idle: Theme.deep
    onClicked: if (event.own) changed()
    Rectangle { x: 13; anchors.verticalCenter: parent.verticalCenter; width: 11; height: 11; radius: 6; color: Agenda.paint(root.event) }
    Column {
        id: page
        x: 36
        y: 8
        width: parent.width - x - 10
        spacing: 2
        Label { width: parent.width; text: root.event.title; font.weight: Font.DemiBold; elide: Text.ElideRight }
        Label {
            width: parent.width
            font.pixelSize: Theme.px(13)
            color: Theme.dim
            elide: Text.ElideRight
            text: root.event.own ? root.event.time : root.event.minutes < 0 ? root.event.calendar : root.event.time + ", " + root.event.calendar
        }
        Row {
            visible: root.event.often !== ""
            spacing: 5
            Icon { anchors.verticalCenter: parent.verticalCenter; name: "restart"; size: 12; color: Theme.dim }
            Label { width: page.width - 17; font.pixelSize: Theme.px(13); color: Theme.dim; elide: Text.ElideRight; text: root.event.often }
        }
        Label { width: parent.width; visible: text !== ""; font.pixelSize: Theme.px(13); color: Theme.dim; wrapMode: Text.Wrap; maximumLineCount: 2; elide: Text.ElideRight; text: root.event.note }
    }
}
