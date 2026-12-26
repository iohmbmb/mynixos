import QtQuick
import Quickshell
import "lib/logic.js" as Logic

FloatingWindow {
    id: win
    title: "Halfmoon Calendar"
    implicitWidth: Math.max(AppSize.width, minimumSize.width)
    implicitHeight: Math.max(AppSize.height, minimumSize.height)
    minimumSize: Qt.size(760, 520)
    color: Theme.panel
    onVisibleChanged: if (!visible) Ui.calendarWindow = false
    onClosed: Ui.calendarWindow = false

    SystemClock { id: clock; precision: SystemClock.Hours }
    MonthGrid { id: grid; today: clock.date }

    property string tag: "mine"        // for the next event
    readonly property bool week: Settings.weekView
    readonly property var typed: Logic.readEvent(field.text, Logic.key(grid.chosen))
    function add() {
        if (typed.title === "")
            return;
        const day = typed.day;
        Agenda.save(Object.assign({ note: "", tag: Agenda.tagOf(tag).id }, typed), "");
        field.text = "";
        maker.leave();
        grid.show(day);
    }
    function pick(day) {
        if (maker.took(day))
            return;
        maker.leave();
        grid.show(day);
    }
    function turn(by) {
        if (!week)
            grid.shift += by;
        else
            grid.show(Logic.dayKey(Logic.dayNumber(Logic.key(grid.chosen)) + by * 7));
    }

    Rectangle {
        id: side
        width: 288
        height: parent.height
        color: Theme.deep
        Flickable {
            anchors.fill: parent
            anchors.margins: 12
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            contentWidth: width
            contentHeight: list.implicitHeight
            Column {
                id: list
                width: parent.width
                spacing: 10
                TextButton { width: parent.width; active: true; text: "Today"; onClicked: grid.reset() }
                CalendarChips { id: chips; width: parent.width }
                CalendarEditor { width: parent.width; what: chips.editing; onDone: chips.editing = "" }
                Item {
                    width: parent.width
                    height: 36
                    Heading { height: parent.height; text: maker.active ? (maker.v.id === "" ? "New event" : "Change the event") : grid.chosenTitle }
                    IconButton { visible: !maker.active; anchors.right: parent.right; icon: "plus"; iconSize: 15; onClicked: maker.make(Logic.key(grid.chosen), 1080, 1140, Agenda.tagOf(win.tag).id) }
                }
                EventEditor { id: maker; width: parent.width; color: Theme.panel; onShowed: day => grid.show(day) }
                Repeater {
                    model: maker.active ? [] : Agenda.on(grid.chosen)
                    EventCard {
                        required property var modelData
                        width: list.width
                        idle: Theme.panel
                        event: modelData
                        onChanged: maker.change(modelData.id, modelData.day)
                    }
                }
                RemindRow { width: parent.width; visible: !maker.active }
                TextButton { width: parent.width; height: 34; size: 13; text: "Connect a calendar"; onClicked: link.show() }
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
            spacing: 4
            TextButton { height: 34; size: 13; idle: win.week ? "transparent" : Theme.raised; text: "Month"; onClicked: Settings.weekView = false }
            TextButton { height: 34; size: 13; idle: win.week ? Theme.raised : "transparent"; text: "Week"; onClicked: { maker.untilPick = false; Settings.weekView = true; } }
            Item { width: 6; height: 1 }
            IconButton { icon: "prev"; onClicked: win.turn(-1) }
            IconButton { icon: "next"; onClicked: win.turn(1) }
            Item { width: 10; height: 1 }
            IconButton { icon: "x"; iconSize: 15; onClicked: Ui.calendarWindow = false }
        }
        WeekView {
            visible: win.week
            y: 54
            width: parent.width
            height: parent.height - y - 100
            chosen: grid.chosen
            today: grid.today
            draft: maker.active && maker.v.id === "" ? maker.v : null
            shade: Agenda.shade(Agenda.tagOf(win.tag).colour)
            onPicked: day => win.pick(day)
            onMade: (day, minutes, end) => {
                if (maker.took(day))
                    return;
                grid.show(day);
                maker.make(day, minutes, end, Agenda.tagOf(win.tag).id);
            }
            onOpened: (id, day) => {
                if (maker.took(day))
                    return;
                grid.show(day);
                maker.change(id, day);
            }
            // A repeated one asks first which ones should move.
            onMoved: (id, from, day, minutes, end) => {
                maker.change(id, from);
                maker.put({ day: day, minutes: minutes, end: end });
                maker.save("");
                grid.show(day);
            }
        }
        Row {
            visible: !win.week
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
            visible: !win.week
            y: 80
            width: parent.width
            height: parent.height - 80 - 96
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
                    border.width: grid.same(day, grid.chosen) || (maker.untilPick && hover.hovered) ? 2 : 0
                    border.color: maker.untilPick && hover.hovered ? Theme.warn : Theme.accent
                    HoverHandler { id: hover }
                    TapHandler { onTapped: win.pick(Logic.key(cell.day)) }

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
                                color: Agenda.paint(modelData)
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
            id: picker
            visible: false
            z: 1
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 88
            width: parent.width - 4
            height: choices.implicitHeight + 20
            radius: 12
            color: Theme.deep
            border.width: 1
            border.color: Theme.raised
            TagPick {
                id: choices
                x: 10
                y: 10
                width: parent.width - 20
                now: Agenda.tagOf(win.tag).id
                onPicked: id => {
                    win.tag = id;
                    picker.visible = false;
                    field.forceActiveFocus();
                }
            }
        }
        Rectangle {
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 36
            width: parent.width - 4
            height: 46
            radius: 12
            color: Theme.deep
            Press {
                x: 5
                anchors.verticalCenter: parent.verticalCenter
                width: 40
                height: 36
                onClicked: picker.visible = !picker.visible
                Rectangle { x: 9; anchors.verticalCenter: parent.verticalCenter; width: 12; height: 12; radius: 6; color: Agenda.shade(Agenda.tagOf(win.tag).colour) }
                Icon { x: 25; anchors.verticalCenter: parent.verticalCenter; name: "down"; size: 11; color: Theme.dim }
            }
            Field {
                id: field
                x: 52
                width: parent.width - 138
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

    // What it understood, before you press Enter
    Label {
        anchors.left: side.right
        anchors.leftMargin: 32
        anchors.right: parent.right
        anchors.rightMargin: 32
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 8
        height: 22
        elide: Text.ElideRight
        font.pixelSize: Theme.px(13)
        color: Theme.dim
        text: field.text.trim() === "" ? "For example: 18:00-19:30 Gym every Tuesday and Thursday"
            : (win.typed.title || "...") + ", " + Agenda.span(win.typed.minutes, win.typed.end).toLowerCase() + ", " + (win.typed.rep ? Logic.often(win.typed.rep).replace("Every", "every") + ", from " : "")
                + Logic.dateOf(win.typed.day).toLocaleDateString(Qt.locale("en_GB"), "dddd d MMMM")
    }

    CalendarLink {
        id: link
        anchors.fill: parent
    }
}
