import QtQuick

// Your tags, the holidays and the connected calendars. The name shows or hides
// one, the arrow opens its editor, which CalendarEditor.qml draws.
Flow {
    id: root
    property string editing: ""        // a tag, or "holidays"
    spacing: 8

    component Chip: Rectangle {
        id: chip
        property string name: ""
        property color dot: Theme.dim
        property string key: ""        // what it is hidden by
        property string edits: ""
        readonly property bool on: Agenda.visible(key)
        width: label.implicitWidth + (edits !== "" ? 62 : 38)
        height: 32
        radius: 10
        color: on ? Theme.raised : "transparent"
        Press {
            width: parent.width - (chip.edits !== "" ? 28 : 0)
            height: parent.height
            onClicked: Agenda.toggle(chip.key)
            Rectangle { x: 12; anchors.verticalCenter: parent.verticalCenter; width: 8; height: 8; radius: 4; color: chip.dot; opacity: chip.on ? 1 : 0.5 }
            Label { id: label; x: 27; height: parent.height; font.pixelSize: Theme.px(13); text: chip.name; color: chip.on ? Theme.text : Theme.dim }
        }
        signal edit()
        IconButton {
            visible: chip.edits !== ""
            anchors.right: parent.right
            width: 28
            height: parent.height
            icon: "down"
            iconSize: 13
            onClicked: chip.edit()
        }
    }
    function edit(what) { editing = editing === what ? "" : what; }

    Repeater {
        model: Agenda.tags
        Chip {
            required property var modelData
            name: modelData.name
            dot: Agenda.shade(modelData.colour)
            key: Agenda.tagKey(modelData.id)
            edits: modelData.id
            onEdit: root.edit(modelData.id)
        }
    }
    Chip {
        name: Holidays.picked.length === 0 ? "Holidays" : Holidays.picked.length === 1 ? "Holidays, " + Holidays.nameOf(Holidays.picked[0]) : "Holidays, " + Holidays.picked.length + " countries"
        key: "Holidays"
        edits: "holidays"
        onEdit: root.edit("holidays")
    }
    Repeater {
        model: Agenda.sources
        Chip {
            required property var modelData
            name: modelData.name + ((Agenda.problems[modelData.name] ?? "") !== "" ? " (offline)" : "")
            dot: Agenda.colour(modelData.name)
            key: modelData.name
        }
    }
    IconButton { width: 32; height: 32; icon: "plus"; iconSize: 15; onClicked: root.editing = Agenda.newTag() }
}
