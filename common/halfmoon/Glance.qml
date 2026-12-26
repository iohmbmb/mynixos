import QtQuick
import Quickshell
import Quickshell.Io
import "lib/logic.js" as Logic

// Quick look: what is in a file, without opening it.
Rectangle {
    id: root
    property var entry: null
    signal closed()
    signal opened()

    readonly property string path: entry?.path ?? ""
    readonly property string name: entry?.name ?? ""
    readonly property string sort: entry === null ? "" : entry.folder ? "folder" : /\.pdf$/i.test(name) ? "pdf"
        : ({ image: "image", play: "video", music: "video", clip: "other" })[Logic.kind(name)] ?? "text"
    property var pages: []
    property string words: ""
    property bool waiting: false

    radius: 16
    color: Theme.deep
    border.width: 1
    border.color: Theme.raised
    clip: true

    function turn(by) {
        const view = sort === "pdf" ? sheets : lines;
        view.contentY = Math.max(0, Math.min(view.contentHeight - view.height, view.contentY + by * view.height * 0.85));
    }

    // Not for every file you only pass on the way.
    onPathChanged: later.restart()
    Component.onCompleted: later.restart()
    Timer {
        id: later
        interval: 120
        onTriggered: {
            root.pages = [];
            root.words = "";
            lines.contentY = 0;
            reader.running = false;
            root.waiting = ["pdf", "video", "text", "folder"].includes(root.sort);
            if (!root.waiting)
                return;
            reader.path = root.path;
            reader.command = ["bash", Quickshell.shellPath("scripts/glance.sh"), root.sort, root.path];
            reader.running = true;
        }
    }
    Process {
        id: reader
        property string path: ""
        stdout: StdioCollector {
            onStreamFinished: {
                // The answer for a file you already left.
                if (reader.path !== root.path)
                    return;
                root.waiting = false;
                if (root.sort === "pdf" || root.sort === "video")
                    root.pages = text.split("\n").filter(l => l !== "");
                else if (root.sort === "folder") {
                    const p = text.trim().split(" ").map(Number);
                    root.words = p[0] + (p[0] === 1 ? " item" : " items") + (p[1] > 0 ? ", " + Logic.size(p[1]) : "");
                } else
                    root.words = text;
            }
        }
    }

    // Clicks stay here instead of reaching the files behind.
    MouseArea { anchors.fill: parent; onDoubleClicked: root.opened() }
    WheelHandler {}

    Label { x: 18; y: 10; width: parent.width - 240; height: 32; text: root.name.replace(/\n/g, " "); textFormat: Text.PlainText; font.weight: Font.Bold; elide: Text.ElideMiddle }
    Label { anchors.right: shut.left; anchors.rightMargin: 12; y: 10; height: 32; font.pixelSize: Theme.px(13); color: Theme.dim
        text: root.entry === null || root.entry.folder ? "" : Logic.size(root.entry.size) }
    IconButton { id: shut; anchors.right: parent.right; anchors.rightMargin: 8; y: 9; icon: "x"; iconSize: 14; onClicked: root.closed() }

    Item {
        id: stage
        x: 16
        y: 50
        width: parent.width - 32
        height: parent.height - y - 16

        Image {
            id: photo
            anchors.fill: parent
            visible: root.sort === "image"
            source: visible && root.path !== "" ? Logic.address(root.path) : ""
            fillMode: Image.PreserveAspectFit
            asynchronous: true
            autoTransform: true
            sourceSize.width: 2400
            sourceSize.height: 2400
        }
        ListView {
            id: sheets
            anchors.fill: parent
            visible: root.pages.length > 0
            clip: true
            spacing: 10
            boundsBehavior: Flickable.StopAtBounds
            model: root.pages
            delegate: Image {
                required property string modelData
                width: sheets.width
                height: sheets.height
                source: Logic.address(modelData)
                fillMode: Image.PreserveAspectFit
                asynchronous: true
                cache: false
            }
        }
        Flickable {
            id: lines
            anchors.fill: parent
            visible: root.sort === "text" && root.words !== ""
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            contentWidth: width
            contentHeight: page.implicitHeight
            Label {
                id: page
                width: lines.width
                text: root.sort === "text" ? root.words : ""
                textFormat: Text.PlainText
                wrapMode: Text.Wrap
                mono: true
                font.pixelSize: Theme.px(13)
                lineHeight: 1.25
            }
        }
        Column {
            anchors.centerIn: parent
            spacing: 12
            visible: note.text !== ""
            Icon { anchors.horizontalCenter: parent.horizontalCenter; name: root.sort === "folder" ? "file" : Logic.kind(root.name); size: 64; color: root.sort === "folder" ? Theme.accent : Theme.dim }
            Label {
                id: note
                anchors.horizontalCenter: parent.horizontalCenter
                color: Theme.dim
                text: root.waiting ? "Looking..." : root.sort === "folder" ? root.words
                    : root.sort === "image" && photo.status !== Image.Error || root.pages.length > 0 || root.sort === "text" && root.words !== "" ? ""
                    : root.entry !== null && root.entry.size === 0 ? "This file is empty" : Logic.kind(root.name) === "music" ? "Enter plays it" : "This one cannot be shown here. Enter opens it"
            }
        }
    }
}
