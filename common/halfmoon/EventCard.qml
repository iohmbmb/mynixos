import QtQuick

// One event. The dot of your own ones changes their tag.
Rectangle {
    id: root
    property var event: ({ title: "", time: "", calendar: "", own: false, id: "", tag: "", shade: -1, minutes: -1 })
    property bool picking: false

    implicitHeight: 50 + (picking ? tags.implicitHeight + 10 : 0)
    radius: 10
    color: Theme.deep
    clip: true
    Press {
        width: 34
        height: 50
        enabled: root.event.own
        onClicked: root.picking = !root.picking
        Rectangle { anchors.centerIn: parent; width: 11; height: 11; radius: 6; color: Agenda.paint(root.event) }
    }
    Label { x: 36; y: 7; width: parent.width - x - (root.event.own ? 40 : 10); text: root.event.title; font.weight: Font.DemiBold; elide: Text.ElideRight }
    Label {
        x: 36
        y: 27
        width: parent.width - x - 10
        font.pixelSize: Theme.px(13)
        color: Theme.dim
        elide: Text.ElideRight
        text: root.event.own ? root.event.time : root.event.minutes < 0 ? root.event.calendar : root.event.time + ", " + root.event.calendar
    }
    // Only your own events can be removed here.
    IconButton {
        visible: root.event.own
        anchors.right: parent.right
        anchors.rightMargin: 6
        y: 11
        width: 28
        height: 28
        icon: "x"
        iconSize: 13
        onClicked: Agenda.remove(root.event)
    }
    TagPick {
        id: tags
        visible: root.picking
        x: 12
        y: 50
        width: parent.width - 24
        now: root.event.tag ?? ""
        onPicked: id => {
            root.picking = false;
            Agenda.retag(root.event, id);
        }
    }
}
