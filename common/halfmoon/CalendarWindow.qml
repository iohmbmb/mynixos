import QtQuick
import Quickshell

FloatingWindow {
    id: win
    title: "Halfmoon Calendar"
    implicitWidth: 1040
    implicitHeight: 660
    minimumSize: Qt.size(760, 520)
    color: Theme.panel
    onVisibleChanged: if (!visible) Ui.calendarWindow = false
    onClosed: Ui.calendarWindow = false

    SystemClock { id: clock; precision: SystemClock.Hours }
    MonthGrid { id: grid; today: clock.date }

    function add() {
        Agenda.add(grid.chosen, field.text);
        field.text = "";
    }

    Rectangle {
        id: side
        width: 224
        height: parent.height
        color: Theme.deep
        Column {
            x: 12
            y: 14
            width: 200
            spacing: 10
            TextButton {
                width: parent.width
                active: true
                text: "Today"
                onClicked: grid.reset()
            }
            CalendarChips { width: parent.width }
            TextButton {
                width: parent.width
                height: 34
                size: 13
                text: "Connect a calendar"
                onClicked: link.show()
            }
            Heading {
                topPadding: 8
                height: 30
                text: grid.chosenTitle
            }
            Repeater {
                model: Agenda.on(grid.chosen)
                Rectangle {
                    id: entry
                    required property var modelData
                    width: 200
                    height: 50
                    radius: 10
                    color: Theme.panel
                    Label {
                        x: 10
                        y: 7
                        width: 150
                        text: entry.modelData.title
                        font.weight: Font.DemiBold
                        elide: Text.ElideRight
                    }
                    Label {
                        x: 10
                        y: 27
                        mono: true
                        font.pixelSize: Theme.px(13)
                        text: entry.modelData.time
                        color: Theme.dim
                    }
                    // Only your own events can be removed here.
                    IconButton {
                        visible: entry.modelData.calendar === "Mine"
                        anchors.right: parent.right
                        anchors.rightMargin: 6
                        anchors.verticalCenter: parent.verticalCenter
                        width: 28
                        height: 28
                        icon: "x"
                        iconSize: 13
                        onClicked: Agenda.remove(entry.modelData)
                    }
                }
            }
        }
    }

    Item {
        anchors.left: side.right
        anchors.leftMargin: 18
        anchors.right: parent.right
        anchors.rightMargin: 18
        height: parent.height

        Label {
            x: 4
            y: 12
            height: 34
            text: grid.title
            font.pixelSize: Theme.px(22)
            font.weight: Font.Bold
        }
        Row {
            anchors.right: parent.right
            y: 12
            IconButton { icon: "prev"; onClicked: grid.shift-- }
            IconButton { icon: "next"; onClicked: grid.shift++ }
            Item { width: 10; height: 1 }
            IconButton { icon: "x"; iconSize: 15; onClicked: Ui.calendarWindow = false }
        }
        Row {
            y: 52
            Repeater {
                model: ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"]
                Label {
                    required property string modelData
                    width: month.width / 7
                    height: 26
                    leftPadding: 8
                    font.pixelSize: Theme.px(13)
                    text: modelData
                    color: Theme.dim
                }
            }
        }
        Item {
            id: month
            y: 80
            width: parent.width
            height: parent.height - 80 - 74
            Scroll { onStep: direction => grid.shift -= direction }
            Repeater {
                model: grid.rows * 7
                Rectangle {
                    id: cell
                    required property int index
                    readonly property date day: grid.day(index)
                    readonly property bool inside: grid.inside(index)
                    readonly property bool isToday: grid.same(day, grid.today)
                    x: (index % 7) * month.width / 7
                    y: Math.floor(index / 7) * month.height / grid.rows
                    width: month.width / 7 - 4
                    height: month.height / grid.rows - 4
                    visible: inside
                    radius: 10
                    clip: true
                    color: hover.hovered ? Theme.raised : Theme.deep
                    border.width: grid.same(day, grid.chosen) ? 2 : 0
                    border.color: Theme.accent
                    HoverHandler { id: hover }
                    TapHandler { onTapped: grid.chosen = cell.day }

                    Rectangle {
                        x: 6
                        y: 6
                        width: 24
                        height: 24
                        radius: 12
                        color: cell.isToday ? Theme.accent : "transparent"
                        Label {
                            anchors.centerIn: parent
                            text: cell.day.getDate()
                            font.pixelSize: Theme.px(13)
                            font.weight: Font.Bold
                            color: cell.isToday ? Theme.ink : cell.index % 7 > 4 ? Theme.dim : Theme.text
                        }
                    }
                    Column {
                        x: 6
                        y: 33
                        width: parent.width - 12
                        spacing: 3
                        Repeater {
                            model: cell.inside ? Agenda.on(cell.day).slice(0, Math.max(1, Math.floor((cell.height - 36) / 23))) : []
                            Rectangle {
                                id: tag
                                required property var modelData
                                width: parent.width
                                height: 20
                                radius: 6
                                color: Agenda.colour(modelData.calendar)
                                Label {
                                    x: 7
                                    width: parent.width - 12
                                    height: 20
                                    font.pixelSize: Theme.px(12)
                                    font.weight: Font.DemiBold
                                    text: tag.modelData.title
                                    color: Theme.ink
                                    elide: Text.ElideRight
                                }
                            }
                        }
                    }
                }
            }
        }
        Rectangle {
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 14
            width: parent.width - 4
            height: 46
            radius: 12
            color: Theme.deep
            Icon { x: 14; anchors.verticalCenter: parent.verticalCenter; name: "plus" }
            Field {
                id: field
                x: 44
                width: parent.width - 130
                height: parent.height
                hint: "Add an event on " + grid.chosen.toLocaleDateString(Qt.locale("en_GB"), "d MMMM")
                onAccepted: win.add()
            }
            TextButton {
                anchors.right: parent.right
                anchors.rightMargin: 5
                anchors.verticalCenter: parent.verticalCenter
                text: "Add"
                onClicked: win.add()
            }
        }
    }

    CalendarLink {
        id: link
        anchors.fill: parent
    }
}
