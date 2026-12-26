import QtQuick
import "lib/logic.js" as Logic

Item {
    id: root

    property bool compact: false
    property alias today: grid.today
    readonly property var events: Agenda.on(grid.chosen)

    readonly property real upper: Math.max(60 + grid.rows * 34, compact ? 0 : beside.implicitHeight) + 12
    implicitHeight: upper + foot.height + (editor.visible ? editor.height + 12 : 0)
    // Typing here needs the keyboard, and keeps it open, see HalfMoon.qml.
    readonly property bool typing: chips.editing !== "" || maker.active
    property real most: 900            // how tall it may get

    function reset() {
        grid.reset();
        leave();
        remind.open = false;
    }
    function leave() {
        chips.editing = "";
        maker.leave();
    }
    function pick(day) {
        if (maker.took(day))
            return;
        maker.leave();
        grid.show(day);
    }

    MonthGrid { id: grid }

    Item {
        id: month
        width: root.compact ? parent.width : 280
        height: parent.height

        IconButton { icon: "prev"; iconSize: 16; onClicked: grid.shift-- }
        Press {
            anchors.horizontalCenter: parent.horizontalCenter
            y: 2
            width: title.implicitWidth + 24
            height: 30
            onClicked: grid.reset()
            Heading {
                id: title
                anchors.centerIn: parent
                text: grid.title
            }
        }
        IconButton { anchors.right: parent.right; icon: "next"; iconSize: 16; onClicked: grid.shift++ }

        Row {
            y: 38
            Repeater {
                model: ["M", "T", "W", "T", "F", "S", "S"]
                Label {
                    required property string modelData
                    width: month.width / 7
                    height: 22
                    horizontalAlignment: Text.AlignHCenter
                    text: modelData
                    font.pixelSize: Theme.px(13)
                    color: Theme.dim
                }
            }
        }
        Grid {
            y: 60
            columns: 7
            Repeater {
                model: grid.rows * 7
                Item {
                    id: cell
                    required property int index
                    readonly property bool inside: grid.inside(index)
                    readonly property date day: grid.day(index)
                    readonly property bool isToday: inside && grid.same(day, grid.today)
                    readonly property bool chosen: inside && grid.same(day, grid.chosen)
                    readonly property var events: inside ? Agenda.on(day) : []

                    width: month.width / 7
                    height: 34

                    Rectangle {
                        anchors.centerIn: parent
                        width: 34
                        height: 34
                        radius: 10
                        visible: cell.inside
                        color: cell.isToday ? Theme.accent : hover.hovered ? Theme.raised : "transparent"
                        border.width: cell.chosen && !cell.isToday ? 2 : 0
                        border.color: Theme.accent
                        Label {
                            anchors.horizontalCenter: parent.horizontalCenter
                            y: 4
                            text: cell.day.getDate()
                            font.weight: cell.isToday ? Font.Bold : Font.Medium
                            color: cell.isToday ? Theme.ink : cell.index % 7 > 4 ? Theme.dim : Theme.text
                        }
                        Rectangle {
                            anchors.horizontalCenter: parent.horizontalCenter
                            y: 25
                            width: 6
                            height: 6
                            radius: 3
                            visible: cell.events.length > 0
                            color: cell.isToday ? Theme.ink : cell.events.length > 0 ? Agenda.paint(cell.events[cell.events.length - 1]) : "transparent"
                        }
                    }
                    HoverHandler { id: hover; enabled: cell.inside }
                    TapHandler { enabled: cell.inside; onTapped: root.pick(Logic.key(cell.day)) }
                }
            }
        }
    }

    Column {
        id: beside
        visible: !root.compact
        x: 308
        width: parent.width - x
        spacing: 6
        Item {
            width: parent.width
            height: 34
            Heading { height: parent.height; text: maker.active ? (maker.v.id === "" ? "New event" : "Change the event") : grid.chosenTitle }
            IconButton {
                visible: !maker.active
                anchors.right: parent.right
                icon: "plus"
                iconSize: 15
                onClicked: {
                    chips.editing = "";
                    maker.make(Logic.key(grid.chosen), 1080, 1140, "mine");
                }
            }
        }
        Flickable {
            visible: maker.active
            width: parent.width
            height: Math.min(maker.implicitHeight, root.most - 110)
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            contentWidth: width
            contentHeight: maker.implicitHeight
            EventEditor { id: maker; width: parent.width; onShowed: day => grid.show(day) }
        }
        Repeater {
            model: maker.active ? [] : root.events.slice(0, 3)
            EventCard {
                required property var modelData
                width: beside.width
                event: modelData
                onChanged: {
                    chips.editing = "";
                    maker.change(modelData.id, modelData.day);
                }
            }
        }
        Label {
            visible: !maker.active && (root.events.length === 0 || root.events.length > 3)
            text: root.events.length === 0 ? "Nothing planned." : "And " + (root.events.length - 3) + " more"
            color: Theme.dim
        }
        RemindRow { id: remind; visible: !maker.active; width: parent.width }
    }

    Item {
        id: foot
        y: root.upper
        width: parent.width
        height: root.compact ? 32 : Math.max(32, chips.implicitHeight)
        CalendarChips {
            id: chips
            visible: !root.compact
            width: parent.width - keys.width - 12
            onEditingChanged: if (editing !== "") maker.leave()
        }
        Row {
            id: keys
            x: root.compact ? (parent.width - width) / 2 : parent.width - width
            anchors.bottom: parent.bottom
            spacing: 6
            TextButton { height: 32; size: 13; idle: "transparent"; text: Config.clock24 ? "24 h" : "12 h"; onClicked: Config.change("clock24", !Config.clock24) }
            TextButton { height: 32; size: 13; text: "Open calendar"; onClicked: Ui.calendarWindow = true }
        }
    }
    CalendarEditor {
        id: editor
        y: foot.y + foot.height + 12
        width: parent.width
        what: root.compact ? "" : chips.editing
        onDone: root.leave()
    }
}
