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
    ToggleRow {
        width: parent.width
        text: "Night light"
        on: Settings.nightLight
        onFlipped: Settings.nightLight = !Settings.nightLight
    }
    LevelRow {
        width: parent.width
        text: "Warmth"
        value: Settings.warmth
        onMoved: v => Settings.warmth = v
    }
}
