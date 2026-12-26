import QtQuick
import Quickshell
import Quickshell.Io
import "lib/logic.js" as Logic

FloatingWindow {
    id: win
    title: "Halfmoon Monitor"
    implicitWidth: Math.max(AppSize.width, minimumSize.width)
    implicitHeight: Math.max(AppSize.height, minimumSize.height)
    minimumSize: Qt.size(760, 480)
    color: Theme.panel
    onVisibleChanged: if (!visible) Ui.monitorWindow = false
    onClosed: Ui.monitorWindow = false

    property int at: -1                // the row picked with the arrow keys
    Processes { id: processes; search: find.text }
    Component.onCompleted: find.forceActiveFocus()

    readonly property var charts: [
        { name: "CPU", key: "cpu", value: Stats.cpu, note: Stats.cpuTemp > 0 ? Math.round(Stats.cpuTemp) + "°C" : "" },
        { name: "GPU", key: "gpu", value: Stats.gpu, note: Math.round(Stats.gpuTemp) + "°C" },
        { name: "VRAM", key: "vram", value: Stats.vramUsed / Stats.vramTotal, note: "of " + Math.round(Stats.vramTotal) + " GB" },
        { name: "RAM", key: "ram", value: Stats.memoryUsed / Stats.memoryTotal, note: "of " + Math.round(Stats.memoryTotal) + " GB" }
    ].filter(c => Stats.hasGpu || (c.key !== "gpu" && c.key !== "vram"))

    Heading {
        x: 24
        y: 12
        height: 34
        text: "Monitor"
    }
    IconButton {
        anchors.right: parent.right
        anchors.rightMargin: 22
        y: 12
        icon: "x"
        iconSize: 15
        onClicked: Ui.monitorWindow = false
    }

    Row {
        id: tiles
        x: 22
        y: 56
        width: parent.width - 44
        spacing: 12
        Repeater {
            model: win.charts.length
            Rectangle {
                id: chart
                required property int index
                readonly property var info: win.charts[index]
                width: (tiles.width - 12 * (win.charts.length - 1)) / win.charts.length
                height: 132
                radius: 14
                clip: true
                color: Theme.deep
                Label { x: 16; y: 12; text: chart.info.name }
                Label { anchors.right: parent.right; anchors.rightMargin: 16; y: 12; mono: true; font.pixelSize: Theme.px(13); text: chart.info.note; color: Theme.dim }
                Label { x: 16; y: 34; mono: true; font.pixelSize: Theme.px(24); font.weight: Font.DemiBold; text: Math.round(chart.info.value * 100) + "%" }
                Graph {
                    y: 66
                    width: parent.width
                    height: 66
                    values: Stats.history[chart.info.key]
                    color: chart.info.value > 0.7 ? Theme.accent : Theme.second
                }
            }
        }
    }

    Item {
        id: header
        x: 22
        y: 200
        width: tiles.width
        height: 44
        Rectangle {
            width: Math.min(360, parent.width - 460)
            height: 40
            radius: 12
            color: Theme.deep
            Icon { x: 12; anchors.verticalCenter: parent.verticalCenter; name: "search"; size: 16; color: Theme.dim }
            Field {
                id: find
                x: 38
                width: parent.width - 50
                height: parent.height
                hint: "Search a process"
                onTextChanged: {
                    win.at = -1;
                    processes.asking = "";
                    list.positionViewAtBeginning();
                }
                Keys.onPressed: event => {
                    const row = processes.rows[win.at];
                    if (event.key === Qt.Key_Escape) {
                        if (text !== "") text = "";
                        else Ui.monitorWindow = false;
                    } else if (event.key === Qt.Key_Down || event.key === Qt.Key_Up) {
                        win.at = Math.max(0, Math.min(processes.rows.length - 1, win.at + (event.key === Qt.Key_Down ? 1 : -1)));
                        list.positionViewAtIndex(win.at, ListView.Contain);
                    } else if (row && (event.key === Qt.Key_Return || event.key === Qt.Key_Enter)) {
                        if (!row.child) processes.open = processes.open === row.group ? "" : row.group;
                    } else if (row && event.key === Qt.Key_Delete && cursorPosition === text.length) {
                        processes.end(row);
                    } else {
                        return;
                    }
                    event.accepted = true;
                }
            }
        }
        TextButton {
            x: parent.width - 330
            y: 4
            width: 100
            height: 32
            size: 13
            idle: processes.sort === "cpu" ? Theme.raised : "transparent"
            text: "CPU"
            onClicked: processes.sort = "cpu"
        }
        TextButton {
            x: parent.width - 220
            y: 4
            width: 110
            height: 32
            size: 13
            idle: processes.sort === "memory" ? Theme.raised : "transparent"
            text: "Memory"
            onClicked: processes.sort = "memory"
        }
    }
    ListView {
        id: list
        x: 22
        y: 250
        width: tiles.width
        height: parent.height - y - 46
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        // Rows are reused by position, so the list does not jump on every reading.
        model: processes.rows.length
        HoverHandler { onHoveredChanged: processes.hold = hovered }
        delegate: Item {
            id: row
            required property int index
            readonly property var info: processes.rows[index] ?? ({ id: "", name: "", child: false, count: 0, open: false, cpu: 0, memory: 0, procs: [], command: "", user: "" })
            readonly property bool stuck: !!processes.stuck[info.id]
            width: ListView.view.width
            height: info.child ? 34 : 42
            Rectangle {
                anchors.fill: parent
                radius: 10
                color: hover.hovered || win.at === row.index ? Theme.raised : "transparent"
            }
            HoverHandler { id: hover }
            TapHandler {
                onTapped: {
                    find.forceActiveFocus();
                    win.at = row.index;
                    if (!row.info.child)
                        processes.open = processes.open === row.info.group ? "" : row.info.group;
                }
            }
            Icon { visible: !row.info.child; x: 10; anchors.verticalCenter: parent.verticalCenter; name: "down"; size: 13; rotation: row.info.open ? 0 : -90; color: Theme.dim }
            Label {
                visible: !row.info.child
                x: 32
                width: parent.width - 380
                anchors.verticalCenter: parent.verticalCenter
                font.weight: Font.DemiBold
                text: row.info.name + (row.info.count > 1 ? "  (" + row.info.count + ")" : "")
                elide: Text.ElideRight
            }
            Label { visible: row.info.child; x: 32; width: 74; anchors.verticalCenter: parent.verticalCenter; mono: true; font.pixelSize: Theme.px(13); text: row.info.child ? row.info.procs[0].pid : ""; color: Theme.dim }
            Label { visible: row.info.child; x: 108; width: parent.width - 456; anchors.verticalCenter: parent.verticalCenter; font.pixelSize: Theme.px(13); text: (row.info.command ?? "") + (row.info.user ? "  (" + row.info.user + ")" : ""); color: Theme.dim; elide: Text.ElideRight }
            Label { x: parent.width - 330; width: 86; anchors.verticalCenter: parent.verticalCenter; horizontalAlignment: Text.AlignRight; mono: true; text: (row.info.cpu * 1).toFixed(1) + "%"; color: row.info.child ? Theme.dim : Theme.text }
            Label { x: parent.width - 220; width: 96; anchors.verticalCenter: parent.verticalCenter; horizontalAlignment: Text.AlignRight; mono: true; text: row.info.memory >= 0.1 ? row.info.memory.toFixed(1) + " GB" : Math.round(row.info.memory * 1024) + " MB"; color: row.info.child ? Theme.dim : Theme.text }
            TextButton {
                anchors.right: parent.right
                anchors.rightMargin: 4
                anchors.verticalCenter: parent.verticalCenter
                height: row.info.child ? 28 : 32
                size: 13
                idle: "transparent"
                active: processes.asking !== "" && processes.asking === row.info.id
                text: processes.busy !== "" && processes.busy === row.info.id ? "Ending..." : active ? "Sure?" : row.stuck ? "Force" : "End"
                onClicked: processes.end(row.info)
            }
        }
    }
    Label {
        x: 34
        y: parent.height - 38
        width: parent.width - 68
        height: 28
        font.pixelSize: Theme.px(13)
        text: processes.note !== "" ? processes.note : processes.rows.length === 0 && find.text !== "" ? "Nothing runs under that name." : "Click a program to see its processes. Arrows to move, Delete to end, Esc to clear."
        color: processes.bad && processes.note !== "" ? Theme.warn : Theme.dim
        elide: Text.ElideRight
    }
}
