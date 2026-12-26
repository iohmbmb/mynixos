import QtQuick
import "lib/logic.js" as Logic

// One file, as a tile or as a row.
Item {
    id: root
    property var entry: ({ name: "", path: "", folder: false, size: 0, date: new Date() })
    property bool row: false
    property bool picked: false
    property bool faded: false
    property bool takes: false         // files may be dropped here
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
    // The picture and the name. Beside them you draw a selection box, see SelectBox.qml.
    function solid(px, py) {
        if (row)
            return px < 56 + Math.min(called.contentWidth, called.width);
        const away = Math.abs(px - width / 2);
        return py < 76 ? py > 10 && away < 36 : py < 82 + called.contentHeight && away < called.contentWidth / 2 + 4;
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
    DropArea {
        anchors.fill: parent
        enabled: root.entry.folder && root.takes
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
