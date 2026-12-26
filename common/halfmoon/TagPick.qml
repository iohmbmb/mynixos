import QtQuick

// Your tags in a row, to choose one.
Flow {
    id: root
    property string now: ""
    signal picked(string id)
    spacing: 6
    Repeater {
        model: Agenda.tags
        Press {
            id: one
            required property var modelData
            width: name.implicitWidth + 38
            height: 32
            idle: Theme.raised
            border.width: root.now === modelData.id ? 2 : 0
            border.color: Theme.accent
            onClicked: root.picked(modelData.id)
            Rectangle { x: 12; anchors.verticalCenter: parent.verticalCenter; width: 8; height: 8; radius: 4; color: Agenda.shade(one.modelData.colour) }
            Label { id: name; x: 27; height: parent.height; font.pixelSize: Theme.px(13); text: one.modelData.name }
        }
    }
}
