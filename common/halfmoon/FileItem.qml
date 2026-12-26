import QtQuick
import "lib/logic.js" as Logic

// One file, as a tile or as a row.
Item {
    id: root
    property var entry: ({ name: "", path: "", folder: false, size: 0, date: new Date() })
    property bool row: false
    property bool picked: false
    property bool faded: false
    signal chosen(string how)
    signal opened()
    signal menu(real x, real y)
    property var carried: null         // gives the paths to drag, null where nothing may be dragged
    property bool landing: false       // something is held over this folder
    signal received(var drop)

    readonly property string kind: entry.folder ? "file" : Logic.kind(entry.name)
    readonly property bool photo: kind === "image" && entry.size < 40e6
    opacity: faded ? 0.45 : 1

    Rectangle {
        anchors.fill: parent
        anchors.margins: root.row ? 1 : 3
        radius: 12
        color: root.picked ? Theme.accent : hover.hovered || root.landing ? Theme.raised : "transparent"
        border.width: root.landing ? 2 : 0
        border.color: Theme.accent
    }
    Item {
        id: art
        x: root.row ? 12 : (root.width - width) / 2
        y: root.row ? (root.height - height) / 2 : 14
        width: root.row ? 24 : 72
        height: root.row ? 24 : 58
        Icon {
            anchors.centerIn: parent
            visible: !root.photo || shot.status !== Image.Ready
            name: root.kind
            size: root.row ? 20 : 44
            color: root.picked ? Theme.ink : root.entry.folder ? Theme.accent : Theme.dim
        }
        Image {
            id: shot
            anchors.fill: parent
            source: root.photo ? Logic.address(root.entry.path) : ""
            fillMode: Image.PreserveAspectFit
            asynchronous: true
            sourceSize.width: 144
            sourceSize.height: 116
        }
    }
    function solid(px, py) {
        if (row)
            return px < 56 + Math.min(called.contentWidth, called.width);
        return Math.abs(px - width / 2) < Math.max(38, called.contentWidth / 2 + 4) && py > 10 && py < 82 + called.contentHeight;
    }
    Label {
        id: called
        x: root.row ? 48 : 8
        y: root.row ? 0 : 78
        width: root.row ? parent.width - 330 : parent.width - 16
        height: root.row ? parent.height : 36
        text: root.entry.name.replace(/\n/g, " ")
        font.pixelSize: Theme.px(root.row ? 14 : 13)
        horizontalAlignment: root.row ? Text.AlignLeft : Text.AlignHCenter
        verticalAlignment: root.row ? Text.AlignVCenter : Text.AlignTop
        wrapMode: root.row ? Text.NoWrap : Text.Wrap
        maximumLineCount: root.row ? 1 : 2
        elide: Text.ElideRight
        color: root.picked ? Theme.ink : Theme.text
    }
    Label {
        visible: root.row
        x: parent.width - 270
        width: 90
        height: parent.height
        horizontalAlignment: Text.AlignRight
        mono: true
        font.pixelSize: Theme.px(13)
        text: root.entry.folder ? "" : Logic.size(root.entry.size)
        color: root.picked ? Theme.ink : Theme.dim
    }
    Label {
        visible: root.row
        x: parent.width - 160
        width: 146
        height: parent.height
        horizontalAlignment: Text.AlignRight
        font.pixelSize: Theme.px(13)
        text: Qt.formatDateTime(root.entry.date, "d MMM yyyy")
        color: root.picked ? Theme.ink : Theme.dim
    }

    HoverHandler { id: hover }
    // A MouseArea, because double clicks do not reach a TapHandler inside a grid.
    MouseArea {
        id: area
        anchors.fill: parent
        preventStealing: true
        drag.target: root.carried && pressedButtons === Qt.LeftButton ? ghost : null
        drag.threshold: 8
        onPressed: mouse => {
            // Beside the picture and the name, a mouse draws a selection box, see
            // SelectBox.qml. A picked file can be held anywhere.
            if (!root.picked && mouse.button === Qt.LeftButton && mouse.source === Qt.MouseEventNotSynthesized && !root.solid(mouse.x, mouse.y)) {
                mouse.accepted = false;
                return;
            }
            if (mouse.button !== Qt.LeftButton || !root.carried)
                return;
            ghost.paths = root.carried();
            ghost.how = mouse.modifiers & Qt.ControlModifier ? "copy" : "move";
        }
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: mouse => {
            if (mouse.button === Qt.RightButton) {
                const p = mapToItem(null, mouse.x, mouse.y);
                root.menu(p.x, p.y);
            } else {
                root.chosen(mouse.modifiers & Qt.ControlModifier ? "add" : mouse.modifiers & Qt.ShiftModifier ? "range" : "one");
            }
        }
        onDoubleClicked: mouse => {
            if (mouse.button === Qt.LeftButton && !(mouse.modifiers & (Qt.ControlModifier | Qt.ShiftModifier)))
                root.opened();
        }
    }

    // What you hold while dragging. The system carries it, so it can also be
    // dropped in other apps.
    Item {
        id: ghost
        property var paths: []
        property string how: "move"
        width: 1
        height: 1
        Drag.active: area.drag.active
        Drag.dragType: Drag.Automatic
        Drag.supportedActions: Qt.CopyAction | Qt.MoveAction
        Drag.proposedAction: Qt.MoveAction
        Drag.imageSource: Qt.resolvedUrl("drag.svg")
        Drag.hotSpot.x: 16
        Drag.hotSpot.y: 16
        Drag.mimeData: ({
            "text/uri-list": paths.map(p => Logic.address(p)).join("\r\n") + "\r\n",
            "application/x-halfmoon-files": how
        })
    }
    DropArea {
        anchors.fill: parent
        enabled: root.entry.folder && root.carried !== null
        onEntered: drag => {
            // A folder does not go into itself.
            if (!drag.hasUrls || Logic.paths(drag.urls).includes(root.entry.path))
                drag.accepted = false;
            else
                root.landing = true;
        }
        onExited: root.landing = false
        onDropped: drop => {
            root.landing = false;
            root.received(drop);
        }
    }
}
