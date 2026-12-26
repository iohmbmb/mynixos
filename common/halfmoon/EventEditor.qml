import QtQuick
import "lib/logic.js" as Logic

// Makes or changes one event. It works on a copy, "v", and writes it with Done.
Rectangle {
    id: root
    property bool active: false
    property var v: ({ id: "", on: 0, day: 20260101, title: "", minutes: 1080, end: 1140, tag: "mine", note: "", rep: null })
    property string asking: ""         // save or erase: which of the repeated ones?
    property bool untilPick: false     // the next day you click is the last one
    signal done()
    signal showed(int day)             // the day it is on now

    visible: active
    implicitHeight: active ? (asking !== "" ? question.implicitHeight : page.implicitHeight) + 28 : 0
    radius: 14
    color: Theme.deep
    Keys.onEscapePressed: leave()

    function put(what) { v = Object.assign({}, v, what); }
    // For a repeated event, "day" is the one you clicked.
    function change(id, day) {
        const e = Agenda.item(id);
        if (!e)
            return;
        const timed = (e.minutes ?? -1) >= 0;
        open({ id: id, on: day, day: day, title: e.title, minutes: timed ? e.minutes : -1, end: !timed ? -1 : e.end > e.minutes ? e.end : Math.min(1440, e.minutes + 60),
            tag: Agenda.tagOf(e.tag).id, note: e.note ?? "", rep: Logic.clean(e.rep, e.day) });
    }
    function make(day, minutes, end, tag) {
        open({ id: "", on: day, day: day, title: "", minutes: minutes, end: end, tag: tag, note: "", rep: null });
        name.forceActiveFocus();
    }
    function open(what) {
        v = what;
        name.text = what.title;
        note.text = what.note;
        asking = "";
        untilPick = false;
        active = true;
    }
    function leave() {
        if (!active)
            return;
        active = false;
        asking = "";
        untilPick = false;
        done();
    }
    function save(which) {
        forceActiveFocus();            // so a time you are still typing counts
        put({ title: name.text, note: note.text });
        if (Agenda.item(v.id)?.rep && which === "") {
            asking = "save";
            return;
        }
        const day = v.day;
        Agenda.save(v, which);
        leave();
        showed(day);
    }
    function erase(which) {
        if (Agenda.item(v.id)?.rep && which === "") {
            asking = "erase";
            return;
        }
        Agenda.erase(v.id, v.on, which);
        leave();
    }
    function step(by) {
        put({ day: Logic.dayKey(Logic.dayNumber(v.day) + by) });
        showed(v.day);
    }
    // True if the click was for the end of the repeats.
    function took(day) {
        if (!untilPick || !v.rep)
            return false;
        put({ rep: Object.assign({}, v.rep, { until: Math.max(day, v.day) }) });
        untilPick = false;
        return true;
    }
    function repeat(every) { put({ rep: every === "" ? null : Logic.clean({ every: every, n: 1, days: [Logic.weekday(v.day)], until: v.rep?.until ?? 0 }, v.day) }); }
    function start(m) {
        const lasts = v.end - v.minutes;
        const a = Math.max(0, Math.min(1425, m));
        put({ minutes: a, end: Math.min(1440, a + lasts) });
    }
    function finish(m) { put({ end: Math.max(v.minutes + 5, Math.min(1440, m === 0 ? 1440 : m)) }); }

    Column {
        id: question
        visible: root.asking !== ""
        x: 14
        y: 14
        width: parent.width - 28
        spacing: 8
        Heading { text: root.asking === "erase" ? "Delete which ones?" : "Change which ones?" }
        Label { width: parent.width; wrapMode: Text.WordWrap; font.pixelSize: Theme.px(13); color: Theme.dim; text: root.asking !== "" ? Logic.often(Agenda.item(root.v.id)?.rep ?? null) : "" }
        Repeater {
            model: [["one", "Only this one"], ["later", "This one and later ones"], ["all", "All of them"]]
            TextButton {
                required property var modelData
                width: question.width
                height: 38
                text: modelData[1]
                onClicked: root.asking === "erase" ? root.erase(modelData[0]) : root.save(modelData[0])
            }
        }
        TextButton { height: 34; idle: "transparent"; text: "Back"; onClicked: root.asking = "" }
    }

    Column {
        id: page
        visible: root.asking === ""
        x: 14
        y: 14
        width: parent.width - 28
        spacing: 11
        Rectangle {
            width: parent.width
            height: 42
            radius: 12
            color: Theme.raised
            Rectangle { x: 14; anchors.verticalCenter: parent.verticalCenter; width: 12; height: 12; radius: 6; color: Agenda.shade(Agenda.tagOf(root.v.tag).colour) }
            Field { id: name; x: 36; width: parent.width - 48; height: parent.height; maximumLength: 300; hint: "What is it?"; onAccepted: root.save("") }
        }
        Item {
            width: parent.width
            height: 34
            IconButton { icon: "prev"; iconSize: 15; onClicked: root.step(-1) }
            Label { anchors.horizontalCenter: parent.horizontalCenter; height: parent.height; font.weight: Font.DemiBold; text: Logic.dateOf(root.v.day).toLocaleDateString(Qt.locale("en_GB"), "dddd d MMMM") }
            IconButton { anchors.right: parent.right; icon: "next"; iconSize: 15; onClicked: root.step(1) }
        }
        ToggleRow {
            property var was: [1080, 1140]
            width: parent.width
            text: "All day"
            on: root.v.minutes < 0
            onFlipped: {
                if (on) {
                    root.put({ minutes: was[0], end: was[1] });
                } else {
                    was = [root.v.minutes, root.v.end];
                    root.put({ minutes: -1, end: -1 });
                }
            }
        }
        Row {
            visible: root.v.minutes >= 0
            width: parent.width
            spacing: 6
            TimeBox { width: (parent.width - 32) / 2; at: Math.max(0, root.v.minutes); onMoved: m => root.start(m) }
            Label { width: 20; height: 42; horizontalAlignment: Text.AlignHCenter; font.pixelSize: Theme.px(13); color: Theme.dim; text: "to" }
            TimeBox { width: (parent.width - 32) / 2; at: Math.max(0, root.v.end); onMoved: m => root.finish(m) }
        }
        Label { font.pixelSize: Theme.px(13); color: Theme.dim; text: "Repeats every" }
        Flow {
            width: parent.width
            spacing: 4
            Repeater {
                model: [["", "Never"], ["day", "Day"], ["week", "Week"], ["month", "Month"], ["year", "Year"]]
                TextButton {
                    required property var modelData
                    height: 32
                    size: 13
                    width: implicitWidth - 8
                    active: (root.v.rep?.every ?? "") === modelData[0]
                    text: modelData[1]
                    onClicked: root.repeat(modelData[0])
                }
            }
        }
        Row {
            visible: root.v.rep?.every === "week"
            spacing: (parent.width - 7 * 32) / 6
            Repeater {
                model: 7
                Press {
                    id: one
                    required property int index
                    readonly property var days: root.v.rep?.days ?? []
                    width: 32
                    height: 32
                    radius: 16
                    idle: Theme.raised
                    active: days.includes(index)
                    onClicked: {
                        const next = days.includes(index) ? days.filter(d => d !== index) : days.concat([index]);
                        if (next.length > 0)
                            root.put({ rep: Object.assign({}, root.v.rep, { days: next.sort() }) });
                    }
                    Label { anchors.centerIn: parent; font.pixelSize: Theme.px(13); font.weight: Font.DemiBold; color: one.ink; text: Logic.weekdays[one.index][0] }
                }
            }
        }
        Item {
            visible: root.v.rep !== null
            width: parent.width
            height: 32
            readonly property int n: root.v.rep?.n ?? 1
            Label { height: parent.height; font.pixelSize: Theme.px(14); text: "Every " + (parent.n > 1 ? parent.n + " " : "") + (root.v.rep?.every ?? "") + (parent.n > 1 ? "s" : "") }
            Row {
                anchors.right: parent.right
                spacing: 4
                IconButton { width: 32; height: 32; idle: Theme.raised; icon: "minus"; iconSize: 12; onClicked: root.put({ rep: Object.assign({}, root.v.rep, { n: Math.max(1, root.v.rep.n - 1) }) }) }
                IconButton { width: 32; height: 32; idle: Theme.raised; icon: "plus"; iconSize: 12; onClicked: root.put({ rep: Object.assign({}, root.v.rep, { n: Math.min(99, root.v.rep.n + 1) }) }) }
            }
        }
        Item {
            visible: root.v.rep !== null
            width: parent.width
            height: 32
            readonly property int until: root.v.rep?.until ?? 0
            Label { width: parent.width - ends.width - 8; height: parent.height; elide: Text.ElideRight; font.pixelSize: Theme.px(14); color: root.untilPick ? Theme.accent : Theme.text
                text: root.untilPick ? "Click the last day" : parent.until > 0 ? "Until " + Logic.dateOf(parent.until).toLocaleDateString(Qt.locale("en_GB"), "d MMMM yyyy") : "No end" }
            TextButton {
                id: ends
                anchors.right: parent.right
                height: 32
                size: 13
                text: root.untilPick ? "Cancel" : parent.until > 0 ? "No end" : "Set an end"
                onClicked: {
                    if (parent.until > 0)
                        root.put({ rep: Object.assign({}, root.v.rep, { until: 0 }) });
                    else
                        root.untilPick = !root.untilPick;
                }
            }
        }
        TagPick { width: parent.width; now: root.v.tag; onPicked: id => root.put({ tag: id }) }
        Rectangle {
            width: parent.width
            height: Math.max(64, Math.min(150, note.contentHeight + 24))
            radius: 12
            color: Theme.raised
            Flickable {
                id: pad
                anchors.fill: parent
                anchors.margins: 12
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                contentWidth: width
                contentHeight: note.contentHeight
                TextEdit {
                    id: note
                    width: pad.width
                    height: Math.max(pad.height, contentHeight)
                    wrapMode: TextEdit.Wrap
                    textFormat: TextEdit.PlainText
                    selectByMouse: true
                    color: Theme.text
                    selectionColor: Theme.accent
                    selectedTextColor: Theme.ink
                    font.family: Config.font
                    font.pixelSize: Theme.px(14)
                    // The line you type on stays in sight.
                    onCursorRectangleChanged: {
                        const c = cursorRectangle;
                        if (c.y < pad.contentY)
                            pad.contentY = c.y;
                        else if (c.y + c.height > pad.contentY + pad.height)
                            pad.contentY = c.y + c.height - pad.height;
                    }
                }
            }
            Label { x: 12; y: 12; visible: note.text === ""; font.pixelSize: Theme.px(14); color: Theme.dim; text: "Notes" }
        }
        Item {
            width: parent.width
            height: 36
            Row {
                spacing: 6
                TextButton { active: true; text: "Done"; onClicked: root.save("") }
                TextButton { idle: "transparent"; text: "Cancel"; onClicked: root.leave() }
            }
            Press {
                visible: root.v.id !== ""
                anchors.right: parent.right
                width: gone.implicitWidth + 24
                height: 36
                onClicked: root.erase("")
                Label { id: gone; anchors.centerIn: parent; font.weight: Font.DemiBold; color: Theme.warn; text: "Delete" }
            }
        }
    }
}
