import QtQuick

Column {
    id: root
    width: 348
    spacing: 8

    Heading { text: "Brightness" }
    Repeater {
        model: Brightness.screens.length
        LevelRow {
            required property int index
            width: root.width
            text: Brightness.screens[index]?.name ?? ""
            value: Brightness.screens[index]?.level ?? 0
            onMoved: v => Brightness.set(index, v)
        }
    }
    Item { width: 1; height: 2 }

    Item {
        width: parent.width
        height: 44
        Heading { text: "Warm light" }
        Label {
            y: 24
            text: Warm.words
            font.pixelSize: Theme.px(13)
            color: Theme.dim
        }
        Toggle {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            on: Warm.on
            onFlipped: Warm.turn(!Warm.on)
        }
    }
    WarmCurve {
        visible: Warm.plan !== "hand"
        width: parent.width
    }
    LevelRow {
        visible: Warm.plan === "hand"
        width: parent.width
        text: "Warmth"
        value: Settings.warmth
        onMoved: v => Settings.warmth = v
    }
    Row {
        spacing: 6
        Repeater {
            model: [["hand", "By hand"], ["sun", "With the sun"], ["hours", "Set hours"]]
            TextButton {
                required property var modelData
                height: 34
                size: 13
                active: Warm.plan === modelData[0]
                text: modelData[1]
                onClicked: Warm.follow(modelData[0])
            }
        }
    }
    Item {
        visible: Warm.plan !== "hand"
        width: parent.width
        height: 34
        Label { height: parent.height; text: "Changes over"; font.pixelSize: Theme.px(13); color: Theme.dim }
        Row {
            anchors.right: parent.right
            spacing: 6
            Repeater {
                model: [[0, "At once"], [30, "30 min"], [90, "1 h 30"]]
                TextButton {
                    required property var modelData
                    height: 34
                    size: 13
                    active: Warm.over === modelData[0]
                    text: modelData[1]
                    onClicked: Settings.warmOver = modelData[0]
                }
            }
        }
    }
}
