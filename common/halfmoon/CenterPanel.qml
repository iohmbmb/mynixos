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

    Component.onCompleted: {
        Tools.loadCopies();
        Notifs.look();
    }
    // The bell opens on notifications again next time.
    Component.onDestruction: Ui.centerTab = "Notifications"

    Row {
        spacing: 8
        Tile { width: 91; icon: "mute"; text: "Silent"; active: Settings.silent; onClicked: Settings.silent = !Settings.silent }
        Tile { width: 91; icon: "moon"; text: "Night light"; active: Settings.nightLight; onClicked: Settings.nightLight = !Settings.nightLight }
        Tile { width: 91; icon: "cup"; text: "Stay awake"; active: Tools.awake; onClicked: Tools.awake = !Tools.awake }
        Tile { width: 91; icon: "rec"; text: Tools.recording ? "Stop" : "Record"; active: Tools.recording; onClicked: Tools.toggleRecording() }
    }

    Grid {
        columns: 3
        spacing: 8
        TextButton { width: 124; height: 34; size: 13; text: Focus.on ? (Focus.resting ? "Break " : "Focus ") + Focus.brief : "Focus"; onClicked: { Ui.close(); Ui.focusWindow = true; } }
        TextButton { width: 124; height: 34; size: 13; text: Phone.phone && Phone.phone.charge >= 0 ? "Phone " + Phone.phone.charge + "%" : "Phone"; onClicked: { Ui.close(); Ui.phoneWindow = true; } }
        TextButton { width: 124; height: 34; size: 13; text: "Screens"; onClicked: { Ui.close(); Ui.screensWindow = true; } }
        TextButton { width: 124; height: 34; size: 13; text: Tools.awake && Rest.until > 0 ? "Awake " + Rest.left : "Sleep"; onClicked: { Ui.close(); Ui.sleepWindow = true; } }
        TextButton { width: 124; height: 34; size: 13; text: Printers.sent.length > 0 ? "Printing..." : "Print"; onClicked: { Ui.close(); Ui.printWindow = true; } }
        TextButton { width: 124; height: 34; size: 13; text: "System"; onClicked: { Ui.close(); Ui.systemWindow = true; } }
    }

    // Timers that are running
    Repeater {
        model: Reminders.timers.slice(0, 4)
        Rectangle {
            id: timer
            required property var modelData
            width: root.width
            height: 42
            radius: 12
            color: Theme.deep
            Icon { x: 14; anchors.verticalCenter: parent.verticalCenter; name: "bell"; size: 16; color: Theme.accent }
            Label { x: 42; width: parent.width - 190; height: parent.height; text: timer.modelData.text || "Timer"; elide: Text.ElideRight }
            Label { anchors.right: parent.right; anchors.rightMargin: 46; height: parent.height; mono: true; font.pixelSize: Theme.px(13); text: Reminders.left(timer.modelData); color: Theme.dim }
            IconButton { anchors.right: parent.right; anchors.rightMargin: 5; anchors.verticalCenter: parent.verticalCenter; icon: "x"; iconSize: 13; onClicked: Reminders.cancel(timer.modelData.id) }
        }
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
        property string opened: ""      // the line whose buttons are showing
        height: Math.min(6, count) * 40 + (opened !== "" ? 42 : 0)
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        model: root.clipboard ? root.found : []
        delegate: Item {
            id: copy
            required property var modelData
            readonly property bool picture: modelData.text.startsWith("Image, ")
            readonly property bool opened: copies.opened === modelData.line
            width: ListView.view.width
            height: opened ? 82 : 40
            Press {
                width: parent.width
                height: 38
                onClicked: Tools.copyAgain(copy.modelData.line)
                Icon { x: 12; anchors.verticalCenter: parent.verticalCenter; name: copy.picture ? "image" : "clip"; size: 16 }
                Label {
                    x: 40
                    width: copy.width - 88
                    anchors.verticalCenter: parent.verticalCenter
                    text: copy.modelData.text
                    elide: Text.ElideRight
                    maximumLineCount: 1
                }
            }
            // What the assistant can do with it.
            IconButton {
                x: parent.width - 38
                y: 2
                icon: "spark"
                iconSize: 16
                idle: Theme.raised
                active: copy.opened
                onClicked: copies.opened = copy.opened ? "" : copy.modelData.line
            }
            Row {
                visible: copy.opened
                x: 4
                y: 41
                spacing: 4
                Repeater {
                    model: copy.picture ? Ollama.quick.slice(4) : Ollama.quick
                    TextButton {
                        required property var modelData
                        height: 34
                        size: 12
                        width: copy.picture ? implicitWidth : 72
                        text: modelData.name
                        onClicked: Ollama.quickly(modelData, copy.modelData)
                    }
                }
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
        Rectangle {
            visible: Notifs.rival !== ""
            width: parent.width
            height: warning.implicitHeight + 64
            radius: 12
            color: Theme.deep
            Label {
                id: warning
                x: 14
                y: 12
                width: parent.width - 28
                wrapMode: Text.Wrap
                text: Notifs.rival + " is showing your notifications, so they do not arrive here."
            }
            TextButton {
                x: 14
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 10
                height: 32
                size: 13
                text: "Show them here instead"
                onClicked: Notifs.takeOver()
            }
        }
        ListView {
            id: notes
            visible: count > 0
            width: parent.width
            height: Math.min(contentHeight, 340)
            spacing: 6
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            model: root.clipboard ? [] : Notifs.list
            delegate: Press {
                id: note
                required property var modelData
                readonly property var actions: Notifs.buttons(modelData)
                width: ListView.view.width
                height: (body.visible ? 62 : 48) + (actions.length > 0 ? 40 : 0)
                radius: 12
                idle: Theme.deep
                onClicked: Notifs.open(modelData)
                NoteArt { x: 12; y: body.visible ? 13 : 8; size: 32; note: note.modelData }
                Label {
                    x: 56
                    y: body.visible ? 11 : 14
                    width: note.width - 56 - hour.implicitWidth - 54
                    text: Notifs.plain(note.modelData.summary) || note.modelData.appName
                    font.weight: Font.DemiBold
                    elide: Text.ElideRight
                }
                Label {
                    id: hour
                    anchors.right: parent.right
                    anchors.rightMargin: 46
                    y: body.visible ? 12 : 15
                    text: Notifs.when(note.modelData)
                    font.pixelSize: Theme.px(12)
                    color: Theme.dim
                }
                Label {
                    id: body
                    x: 56
                    y: 32
                    width: note.width - 106
                    visible: text !== ""
                    text: Notifs.plain(note.modelData.body)
                    font.pixelSize: Theme.px(13)
                    color: Theme.dim
                    elide: Text.ElideRight
                    maximumLineCount: 1
                }
                Row {
                    x: 56
                    y: parent.height - 38
                    spacing: 6
                    Repeater {
                        model: note.actions
                        TextButton {
                            required property var modelData
                            height: 30
                            size: 12
                            width: Math.min(implicitWidth, 110)
                            clip: true
                            idle: Theme.raised
                            text: modelData.text
                            onClicked: Notifs.press(note.modelData, modelData)
                        }
                    }
                }
                IconButton {
                    anchors.right: parent.right
                    anchors.rightMargin: 6
                    y: 8
                    icon: "x"
                    iconSize: 14
                    onClicked: Notifs.close(note.modelData)
                }
            }
        }
        Label {
            visible: Notifs.list.length === 0
            text: "Nothing new."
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
