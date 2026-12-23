import QtQuick
import Quickshell.Services.Mpris

Column {
    id: root
    width: 388
    spacing: 10

    readonly property var player: Mpris.players.values.find(p => p.isPlaying) ?? Mpris.players.values[0] ?? null
    property string asking: ""
    readonly property bool clipboard: Ui.centerTab === "Clipboard"
    readonly property var found: Tools.copies.filter(c => c.text.toLowerCase().includes(search.text.toLowerCase()))

    Component.onCompleted: Tools.loadCopies()
    // The bell opens on notifications again next time.
    Component.onDestruction: Ui.centerTab = "Notifications"

    Row {
        spacing: 8
        Tile { width: 91; icon: "mute"; text: "Silent"; active: Settings.silent; onClicked: Settings.silent = !Settings.silent }
        Tile { width: 91; icon: "moon"; text: "Night light"; active: Settings.nightLight; onClicked: Settings.nightLight = !Settings.nightLight }
        Tile { width: 91; icon: "cup"; text: "Stay awake"; active: Tools.awake; onClicked: Tools.awake = !Tools.awake }
        Tile { width: 91; icon: "rec"; text: Tools.recording ? "Stop" : "Record"; active: Tools.recording; onClicked: Tools.toggleRecording() }
    }

    Rectangle {
        visible: root.player !== null
        width: parent.width
        height: 76
        radius: 12
        color: Theme.deep
        Rectangle {
            x: 12
            y: 12
            width: 52
            height: 52
            radius: 8
            color: Theme.accent
            clip: true
            Icon {
                anchors.centerIn: parent
                name: "music"
                size: 26
                color: Theme.ink
            }
            Image {
                anchors.fill: parent
                source: root.player?.trackArtUrl ?? ""
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                sourceSize.width: 104
                sourceSize.height: 104
            }
        }
        Label {
            x: 76
            y: 12
            width: 190
            text: root.player?.trackTitle || "Nothing playing"
            font.weight: Font.Bold
            elide: Text.ElideRight
        }
        Label {
            x: 76
            y: 32
            width: 190
            text: root.player?.trackArtist || root.player?.identity || ""
            font.pixelSize: Theme.px(13)
            color: Theme.dim
            elide: Text.ElideRight
        }
        Rectangle {
            x: 76
            y: 58
            width: 190
            height: 4
            radius: 2
            color: Theme.raised
            Rectangle {
                width: parent.width * Math.min(1, (root.player?.length ?? 0) > 0 ? root.player.position / root.player.length : 0)
                height: 4
                radius: 2
                color: Theme.accent
            }
        }
        Row {
            anchors.right: parent.right
            anchors.rightMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            IconButton { icon: "back"; opacity: root.player?.canGoPrevious ? 1 : 0.4; onClicked: if (root.player.canGoPrevious) root.player.previous() }
            IconButton { icon: root.player?.isPlaying ? "pause" : "play"; onClicked: if (root.player.canTogglePlaying) root.player.togglePlaying() }
            IconButton { icon: "fwd"; opacity: root.player?.canGoNext ? 1 : 0.4; onClicked: if (root.player.canGoNext) root.player.next() }
        }
        // Players do not announce their position, so it is asked for.
        Timer {
            interval: 1000
            running: root.player?.isPlaying ?? false
            repeat: true
            onTriggered: root.player.positionChanged()
        }
    }

    Item {
        width: parent.width
        height: 32
        Row {
            spacing: 4
            Repeater {
                model: ["Notifications", "Clipboard"]
                TextButton {
                    required property string modelData
                    height: 32
                    size: 14
                    text: modelData
                    idle: Ui.centerTab === modelData ? Theme.raised : "transparent"
                    onClicked: Ui.centerTab = modelData
                }
            }
        }
        TextButton {
            visible: (root.clipboard ? Tools.copies : Notifs.list).length > 0
            anchors.right: parent.right
            height: 32
            idle: "transparent"
            size: 13
            text: "Clear all"
            onClicked: root.clipboard ? Tools.clearCopies() : Notifs.clear()
        }
    }

    Rectangle {
        visible: root.clipboard && Tools.copies.length > 0
        width: parent.width
        height: 38
        radius: 10
        color: Theme.deep
        Icon { x: 12; anchors.verticalCenter: parent.verticalCenter; name: "search"; size: 16 }
        Field {
            id: search
            x: 40
            width: parent.width - 52
            height: parent.height
            font.pixelSize: Theme.px(14)
            hint: "Search what you copied"
            Keys.onEscapePressed: Ui.close()
        }
    }
    ListView {
        id: copies
        visible: root.clipboard && count > 0
        width: parent.width
        height: Math.min(6, count) * 40
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        model: root.clipboard ? root.found : []
        delegate: Press {
            id: copy
            required property var modelData
            width: ListView.view.width
            height: 38
            onClicked: Tools.copyAgain(modelData.line)
            Icon { x: 12; anchors.verticalCenter: parent.verticalCenter; name: copy.modelData.text.startsWith("Image, ") ? "image" : "clip"; size: 16 }
            Label {
                x: 40
                width: copy.width - 52
                anchors.verticalCenter: parent.verticalCenter
                text: copy.modelData.text
                elide: Text.ElideRight
                maximumLineCount: 1
            }
        }
    }
    Label {
        visible: root.clipboard && copies.count === 0
        text: Tools.copies.length === 0 ? "Nothing copied yet." : "No match."
        color: Theme.dim
    }

    Column {
        visible: !root.clipboard
        width: parent.width
        spacing: 6
        Repeater {
            model: Notifs.list.slice(0, 5)
            Item {
                id: note
                required property var modelData
                width: root.width
                height: 56
                Press {
                    anchors.fill: parent
                    radius: 12
                    idle: Theme.deep
                    onClicked: Notifs.open(note.modelData)
                    Icon {
                        x: 14
                        anchors.verticalCenter: parent.verticalCenter
                        name: "chat"
                    }
                    Label {
                        x: 46
                        y: 9
                        width: note.width - 100
                        text: Notifs.plain(note.modelData.summary) || note.modelData.appName
                        font.weight: Font.DemiBold
                        elide: Text.ElideRight
                    }
                    Label {
                        x: 46
                        y: 29
                        width: note.width - 100
                        text: Notifs.plain(note.modelData.body) || note.modelData.appName
                        font.pixelSize: Theme.px(13)
                        color: Theme.dim
                        elide: Text.ElideRight
                    }
                }
                IconButton {
                    anchors.right: parent.right
                    anchors.rightMargin: 8
                    anchors.verticalCenter: parent.verticalCenter
                    icon: "x"
                    iconSize: 14
                    onClicked: note.modelData.dismiss()
                }
            }
        }
        Label {
            visible: Notifs.list.length === 0 || Notifs.list.length > 5
            text: Notifs.list.length === 0 ? "Nothing new." : "And " + (Notifs.list.length - 5) + " more"
            color: Theme.dim
        }
    }

    // Everything except Lock asks once more, so a slip costs nothing.
    Row {
        spacing: 8
        Repeater {
            model: [
                { icon: "lock", text: "Lock", action: "lock" },
                { icon: "out", text: "Log out", action: "logout" },
                { icon: "restart", text: "Restart", action: "reboot" },
                { icon: "power", text: "Shut down", action: "poweroff" }
            ]
            Tile {
                required property var modelData
                width: 91
                idle: Theme.deep
                icon: modelData.icon
                active: root.asking === modelData.action
                text: active ? "Sure?" : modelData.text
                onClicked: {
                    if (modelData.action === "lock" || active)
                        Tools.power(modelData.action);
                    else
                        root.asking = modelData.action;
                }
            }
        }
    }
    Timer {
        running: root.asking !== ""
        interval: 4000
        onTriggered: root.asking = ""
    }
}
