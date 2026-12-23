import QtQuick

// Shows or hides each calendar.
Flow {
    id: root
    spacing: 8
    Repeater {
        model: Agenda.calendars
        Press {
            id: chip
            required property string modelData
            readonly property bool on: Agenda.visible(modelData)
            readonly property string problem: Agenda.problems[modelData] ?? ""
            width: name.implicitWidth + 38
            height: 32
            idle: on ? Theme.raised : "transparent"
            onClicked: Agenda.toggle(modelData)
            Rectangle {
                x: 12
                anchors.verticalCenter: parent.verticalCenter
                width: 8
                height: 8
                radius: 4
                color: Agenda.colour(chip.modelData)
            }
            Label {
                id: name
                x: 27
                anchors.verticalCenter: parent.verticalCenter
                font.pixelSize: Theme.px(13)
                text: chip.modelData + (chip.problem !== "" ? " (offline)" : "")
                color: chip.on ? Theme.text : Theme.dim
            }
        }
    }
}
