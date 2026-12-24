import QtQuick
import Quickshell
import "lib/logic.js" as Logic

// Print files: drop them here, choose a printer, print.
FloatingWindow {
    id: win
    title: "Halfmoon Print"
    implicitWidth: 720
    implicitHeight: 720
    minimumSize: Qt.size(560, 420)
    color: Theme.panel
    onVisibleChanged: if (!visible) Ui.printWindow = false
    onClosed: Ui.printWindow = false
    Component.onCompleted: Printers.watchers++
    Component.onDestruction: Printers.watchers--

    property string picked: ""         // or else the usual one
    readonly property var printer: Printers.list.find(p => p.name === picked) ?? Printers.list[0] ?? null
    property int copies: 1
    property string sides: ""          // "", one or both. Empty: as the printer does it
    property string ink: ""            // "", colour or grey
    property bool adding: false

    Heading { x: 24; y: 14; height: 40; text: "Print" }
    IconButton { anchors.right: parent.right; anchors.rightMargin: 22; y: 14; width: 40; height: 40; icon: "x"; iconSize: 15; onClicked: Ui.printWindow = false }

    Flickable {
        x: 22
        y: 62
        width: parent.width - 44
        height: parent.height - y - 78
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        contentWidth: width
        contentHeight: page.implicitHeight + 16
        Column {
            id: page
            width: parent.width
            spacing: 8

            // The files
            Rectangle {
                width: parent.width
                height: papers.implicitHeight + 28
                radius: 16
                color: drop.containsDrag ? Theme.raised : Theme.deep
                border.width: drop.containsDrag ? 2 : 0
                border.color: Theme.accent
                Column {
                    id: papers
                    x: 14
                    y: 14
                    width: parent.width - 28
                    spacing: 4
                    Label {
                        width: parent.width
                        visible: Printers.files.length === 0
                        topPadding: 18
                        bottomPadding: 18
                        horizontalAlignment: Text.AlignHCenter
                        wrapMode: Text.WordWrap
                        text: "Drop files here: PDF, pictures or text. In Files, right-click one and choose Print."
                        color: Theme.dim
                    }
                    Repeater {
                        model: Printers.files
                        Item {
                            id: paper
                            required property string modelData
                            width: papers.width
                            height: 36
                            Icon { x: 6; anchors.verticalCenter: parent.verticalCenter; name: "note"; size: 16; color: Theme.accent }
                            Label { x: 34; width: parent.width - 76; height: parent.height; text: paper.modelData.split("/").pop(); elide: Text.ElideMiddle }
                            IconButton { anchors.right: parent.right; icon: "x"; iconSize: 13; onClicked: Printers.files = Printers.files.filter(f => f !== paper.modelData) }
                        }
                    }
                }
                DropArea {
                    id: drop
                    anchors.fill: parent
                    onEntered: drag => { if (!drag.hasUrls) drag.accepted = false; }
                    onDropped: d => {
                        Printers.add(Logic.paths(d.urls));
                        d.accept(Qt.CopyAction);
                    }
                }
            }

            // The printers
            Heading { height: 36; verticalAlignment: Text.AlignBottom; text: "Printer" }
            Label {
                width: parent.width
                visible: Printers.list.length === 0
                wrapMode: Text.WordWrap
                lineHeight: 1.2
                color: Printers.known && !Printers.on ? Theme.warn : Theme.dim
                text: !Printers.known ? "Looking for printers..."
                    : !Printers.on ? "Printing is off on this computer. Rebuild with the current halfmoon.nix, or set services.printing.enable = true;."
                    : "None found yet. The printer must be on, and on the same network or plugged in by USB. If it does not appear, add it by its address."
            }
            Repeater {
                model: Printers.list
                Press {
                    id: one
                    required property var modelData
                    readonly property bool chosen: win.printer?.name === modelData.name
                    width: page.width
                    height: 58
                    radius: 14
                    idle: chosen ? Theme.raised : Theme.deep
                    border.width: chosen ? 2 : 0
                    border.color: Theme.accent
                    onClicked: win.picked = modelData.name
                    Icon { x: 16; anchors.verticalCenter: parent.verticalCenter; name: "print"; size: 20; color: one.chosen ? Theme.accent : Theme.dim }
                    Label { x: 50; y: 9; width: more.x - 60; text: one.modelData.nice; font.weight: Font.Bold; elide: Text.ElideRight }
                    Label {
                        x: 50
                        y: 31
                        font.pixelSize: Theme.px(13)
                        color: one.modelData.state === "stopped" ? Theme.warn : Theme.dim
                        text: (one.modelData.state === "stopped" ? "Stopped. Check paper and ink" : one.modelData.state === "printing" ? "Printing" : one.modelData.added ? "Ready" : "Found on the network")
                            + (one.modelData.usual ? ", your usual one" : "")
                    }
                    Row {
                        id: more
                        anchors.right: parent.right
                        anchors.rightMargin: 10
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 6
                        visible: one.chosen
                        TextButton { height: 34; size: 13; idle: Theme.deep; visible: !one.modelData.usual; text: "Make usual"; onClicked: Printers.run("Choosing it...", ["usual", one.modelData.name]) }
                        TextButton { height: 34; size: 13; idle: Theme.deep; text: "Test page"; onClicked: Printers.test(one.modelData.name) }
                        TextButton { height: 34; size: 13; idle: Theme.deep; visible: !one.modelData.added && one.modelData.address !== ""; text: "Keep"; onClicked: Printers.run("Adding it...", ["add", one.modelData.name, one.modelData.address]) }
                        IconButton { visible: one.modelData.added; idle: Theme.deep; icon: "x"; iconSize: 13; onClicked: Printers.run("Removing it...", ["remove", one.modelData.name]) }
                    }
                }
            }
            TextButton { visible: Printers.on && !win.adding; height: 36; size: 13; text: "Add one by its address"; onClicked: { win.adding = true; address.forceActiveFocus(); } }
            Row {
                visible: win.adding
                spacing: 8
                Rectangle {
                    width: 200
                    height: 44
                    radius: 12
                    color: Theme.deep
                    Field { id: called; x: 14; width: parent.width - 28; height: parent.height; hint: "Name" }
                }
                Rectangle {
                    width: 270
                    height: 44
                    radius: 12
                    color: Theme.deep
                    Field { id: address; x: 14; width: parent.width - 28; height: parent.height; hint: "Address, like 192.168.1.50"; onAccepted: win.addIt() }
                }
                TextButton { height: 44; active: address.text !== ""; text: "Add"; onClicked: win.addIt() }
            }

            // How
            Heading { height: 36; verticalAlignment: Text.AlignBottom; text: "How" }
            Row {
                spacing: 8
                Label { width: 90; height: 40; text: "Copies" }
                TextButton { width: 44; height: 40; text: "-"; onClicked: win.copies = Math.max(1, win.copies - 1) }
                Label { width: 40; height: 40; horizontalAlignment: Text.AlignHCenter; mono: true; text: win.copies }
                TextButton { width: 44; height: 40; text: "+"; onClicked: win.copies = Math.min(99, win.copies + 1) }
                Item { width: 14; height: 1 }
                Label { width: 56; height: 40; text: "Pages" }
                Rectangle {
                    width: 170
                    height: 40
                    radius: 12
                    color: Theme.deep
                    Field { id: pages; x: 12; width: parent.width - 24; height: parent.height; hint: "All, or 1-3,5" }
                }
            }
            Repeater {
                model: [
                    { name: "Sides", key: "sides", choices: [["", "Usual"], ["one", "One side"], ["both", "Both sides"]] },
                    { name: "Ink", key: "ink", choices: [["", "Usual"], ["colour", "Colour"], ["grey", "Black and white"]] }
                ]
                Row {
                    id: option
                    required property var modelData
                    spacing: 8
                    Label { width: 90; height: 40; text: option.modelData.name }
                    Repeater {
                        model: option.modelData.choices
                        TextButton {
                            required property var modelData
                            height: 40
                            text: modelData[1]
                            active: win[option.modelData.key] === modelData[0]
                            onClicked: win[option.modelData.key] = modelData[0]
                        }
                    }
                }
            }

            // What waits
            Heading { visible: Printers.jobs.length > 0; height: 36; verticalAlignment: Text.AlignBottom; text: "Waiting to print" }
            Repeater {
                model: Printers.jobs
                Rectangle {
                    id: job
                    required property var modelData
                    width: page.width
                    height: 42
                    radius: 12
                    color: Theme.deep
                    Label { x: 14; width: parent.width - 150; height: parent.height; text: Logic.printerName(job.modelData.id.replace(/-(\d+)$/, ", number $1")); elide: Text.ElideRight }
                    Label { anchors.right: parent.right; anchors.rightMargin: 50; height: parent.height; font.pixelSize: Theme.px(13); text: Logic.size(job.modelData.size); color: Theme.dim }
                    IconButton { anchors.right: parent.right; anchors.rightMargin: 5; anchors.verticalCenter: parent.verticalCenter; icon: "x"; iconSize: 13; onClicked: Printers.run("Cancelling...", ["cancel", job.modelData.id]) }
                }
            }
        }
    }

    function addIt() {
        const to = address.text.trim();
        const name = (called.text.trim() || "Printer").normalize("NFD").replace(/[\u0300-\u036f]/g, "").replace(/[^A-Za-z0-9_.-]+/g, "_").replace(/^[-_]+|_+$/g, "") || "Printer";
        if (to !== "")
            Printers.run("Adding it. This can take a moment...", ["add", name, to], ok => {
                if (!ok)
                    return;
                win.adding = false;
                win.picked = name;
                address.text = "";
                called.text = "";
            });
    }

    Label {
        x: 24
        y: parent.height - 62
        width: parent.width - 230
        height: 48
        wrapMode: Text.WordWrap
        maximumLineCount: 2
        elide: Text.ElideRight
        text: Printers.doing !== "" ? Printers.doing : Printers.problem !== "" ? Printers.problem + "." : ""
        color: Printers.doing !== "" ? Theme.dim : Theme.warn
    }
    TextButton {
        anchors.right: parent.right
        anchors.rightMargin: 22
        y: parent.height - 62
        width: 160
        height: 46
        size: 15
        readonly property bool ready: Printers.files.length > 0 && win.printer !== null && Printers.doing === ""
        active: ready
        text: "Print"
        onClicked: if (ready) Printers.send(win.printer.name, { copies: win.copies, sides: win.sides, ink: win.ink, pages: pages.text })
    }
}
