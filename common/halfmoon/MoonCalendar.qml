import QtQuick

Item {
    id: root

    property bool compact: false
    property alias today: grid.today
    readonly property var events: Agenda.on(grid.chosen)

    readonly property real upper: Math.max(60 + grid.rows * 34, compact ? 0 : beside.implicitHeight) + 12
    implicitHeight: upper + foot.height + (editor.visible ? editor.height + 12 : 0)
    // Typing here needs the keyboard, and keeps it open, see HalfMoon.qml.
    readonly property bool typing: chips.editing !== ""

    function reset() {
        grid.reset();
        leave();
        remind.open = false;
    }
    function leave() { chips.editing = ""; }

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
                    TapHandler { enabled: cell.inside; onTapped: grid.chosen = cell.day }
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
        Heading {
            height: 34
            text: grid.chosenTitle
        }
        Repeater {
            model: root.events.slice(0, 3)
            EventCard {
                required property var modelData
                width: parent.width
                event: modelData
            }
        }
        Label {
            visible: root.events.length !== 1 && root.events.length !== 2 && root.events.length !== 3
            text: root.events.length === 0 ? "Nothing planned." : "And " + (root.events.length - 3) + " more"
            color: Theme.dim
        }
        RemindRow { id: remind; width: parent.width }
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
