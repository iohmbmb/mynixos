import QtQuick

// When you are told about an event. A click opens the choices.
Column {
    id: root
    property bool open: false
    spacing: 6
    Press {
        width: row.implicitWidth + 16
        height: 30
        onClicked: root.open = !root.open
        Row {
            id: row
            x: 8
            height: parent.height
            spacing: 7
            Icon { anchors.verticalCenter: parent.verticalCenter; name: "bell"; size: 14; color: Theme.dim }
            Label { height: parent.height; font.pixelSize: Theme.px(13); color: Theme.dim; text: Config.remindBefore <= 0 ? "No reminders" : "Reminds you " + (Config.remindBefore === 60 ? "1 h" : Config.remindBefore + " min") + " before" }
            Icon { anchors.verticalCenter: parent.verticalCenter; name: "down"; size: 12; color: Theme.dim }
        }
    }
    Flow {
        width: root.width
        visible: root.open
        spacing: 6
        Repeater {
            model: [[0, "Never"], [5, "5 min"], [10, "10 min"], [15, "15 min"], [30, "30 min"], [60, "1 h"]]
            TextButton {
                required property var modelData
                height: 32
                size: 13
                active: Config.remindBefore === modelData[0]
                text: modelData[1]
                onClicked: {
                    Config.change("remindBefore", modelData[0]);
                    root.open = false;
                }
            }
        }
    }
}
