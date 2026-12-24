import QtQuick
import Quickshell
import "lib/logic.js" as Logic

FloatingWindow {
    id: win
    title: "Halfmoon Files"
    implicitWidth: 1100
    implicitHeight: 700
    minimumSize: Qt.size(720, 440)
    color: Theme.panel
    onVisibleChanged: if (!visible) Ui.filesWindow = false
    onClosed: Ui.filesWindow = false

    readonly property bool rows: Settings.filesList
    property var choices: []           // what the open menu offers
    property var question: null        // { title, text, hint, button, run }

    FilesModel {
        id: files
        onMoved: {
            view.contentY = 0;
            view.keep = 0;
            keys.forceActiveFocus();
        }
        // A live change must not throw you back to the top.
        onEntriesChanged: Qt.callLater(() => view.contentY = Math.max(0, Math.min(view.keep, view.contentHeight - view.height)))
    }

    function ask(title, text, hint, button, run) {
        question = { title: title, hint: hint, button: button, run: run };
        answer.text = text;
        answer.forceActiveFocus();
        const dot = text.lastIndexOf(".");
        answer.select(0, dot > 0 ? dot : text.length);
    }
    function settle() {
        question = null;
        keys.forceActiveFocus();
    }
    function rename() {
        const e = files.chosen[0];
        if (files.chosen.length === 1 && !files.inTrash)
            ask("Rename", e.name, "New name", "Rename", name => FileJobs.add("Renaming", ["rename", e.path, name]));
    }
    function newFolder() {
        if (!files.inTrash)
            ask("New folder", "", "Name", "Create", name => FileJobs.add("Creating", ["folder", files.path, name]));
    }
    function sure(title, button, run) {
        question = { title: title, hint: "", button: button, run: run };
        keys.forceActiveFocus();
    }
    function erase() {
        const n = files.chosen.length;
        if (n === 0)
            return;
        const what = n === 1 ? files.chosen[0].name + (files.chosen[0].folder ? " and everything in it" : "") : n + " items";
        const paths = files.chosen.map(e => e.path);
        sure("Delete " + what + " forever? This cannot be undone.", "Delete", files.inTrash ? () => files.erase() : () => files.deleteForever(paths));
    }
    function confirm() {
        const q = question;
        if (!q || (q.hint !== "" && answer.text.trim() === ""))
            return;
        settle();
        q.run(answer.text);
    }

    function itemMenu(x, y) {
        const one = files.chosen.length === 1 ? files.chosen[0] : null;
        if (files.inTrash)
            choices = [{ icon: "restart", text: "Put back", run: () => files.restore() }, { icon: "x", text: "Delete forever", run: () => win.erase() }];
        else
            choices = [
                { icon: "play", text: "Open", run: () => files.openChosen() },
                one?.folder ? { icon: "term", text: "Open in a terminal", run: () => files.terminal(one.path) } : null,
                { icon: "clip", text: "Copy", run: () => files.hold(false) },
                { icon: "out", text: "Cut", run: () => files.hold(true) },
                one ? { icon: "note", text: "Rename", run: () => win.rename() } : null,
                one ? { icon: "pin", text: "Copy the address", run: () => Tools.copy(one.path) } : null,
                files.chosen.every(e => !e.folder) ? { icon: "print", text: "Print", run: () => { Printers.add(files.chosen.map(e => e.path)); Ui.printWindow = true; } } : null,
                Phone.phone && files.chosen.every(e => !e.folder) ? { icon: "phone", text: "Send to " + Phone.phone.name, run: () => Phone.send(files.chosen.map(e => e.path)) } : null,
                { icon: "x", text: "Move to the Trash", run: () => files.discard() },
                { icon: "x", text: "Delete forever", run: () => win.erase() }
            ].filter(c => c);
        menu.show(x, y);
    }
    function emptyMenu(x, y) {
        files.picked = {};
        choices = files.inTrash
            ? [{ icon: "x", text: "Empty the Trash", run: () => win.sure("Delete everything in the Trash for good?", "Delete", () => FileJobs.add("Emptying the Trash", ["empty"])) }]
            : [
                { icon: "plus", text: "New folder", run: () => win.newFolder() },
                FileJobs.held ? { icon: "clip", text: "Paste " + (FileJobs.held.paths.length === 1 ? "1 item" : FileJobs.held.paths.length + " items"), run: () => files.paste() } : null,
                { icon: "term", text: "Open a terminal here", run: () => files.terminal(files.path) },
                { icon: "grid", text: Settings.filesHidden ? "Hide hidden files" : "Show hidden files", run: () => Settings.filesHidden = !Settings.filesHidden },
                { icon: "note", text: "Select everything", run: () => files.pickAll() }
            ].filter(c => c);
        menu.show(x, y);
    }

    Item {
        id: keys
        anchors.fill: parent
        focus: true
        Component.onCompleted: forceActiveFocus()
        Keys.onPressed: event => {
            const ctrl = event.modifiers & Qt.ControlModifier;
            const across = win.rows ? 1 : view.across;
            const step = by => {
                const from = files.chosen.length > 0 ? files.anchor : by > 0 ? -1 : files.entries.length;
                const to = Math.max(0, Math.min(files.entries.length - 1, from + by));
                files.pick(to, "one");
                view.positionViewAtIndex(to, GridView.Contain);
                view.keep = view.contentY;
            };
            event.accepted = true;
            if (win.question) {
                if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) win.confirm();
                else if (event.key === Qt.Key_Escape) win.settle();
            }
            else if (event.key === Qt.Key_Escape && menu.visible) menu.visible = false;
            else if (event.key === Qt.Key_Escape && files.filter !== "") search.text = "";
            else if (event.key === Qt.Key_Escape) files.picked = {};
            else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) files.openChosen();
            else if (event.key === Qt.Key_Backspace) files.up();
            else if (event.key === Qt.Key_Delete) files.inTrash || (event.modifiers & Qt.ShiftModifier) ? win.erase() : files.discard();
            else if (event.key === Qt.Key_F2) win.rename();
            else if (event.key === Qt.Key_Left && (event.modifiers & Qt.AltModifier)) files.back();
            else if (event.key === Qt.Key_Right && (event.modifiers & Qt.AltModifier)) files.forward();
            else if (event.key === Qt.Key_Right) step(1);
            else if (event.key === Qt.Key_Left) step(-1);
            else if (event.key === Qt.Key_Down) step(across);
            else if (event.key === Qt.Key_Up) step(-across);
            else if (ctrl && event.key === Qt.Key_C) files.hold(false);
            else if (ctrl && event.key === Qt.Key_X) files.hold(true);
            else if (ctrl && event.key === Qt.Key_V) files.paste();
            else if (ctrl && event.key === Qt.Key_A) files.pickAll();
            else if (ctrl && event.key === Qt.Key_H) Settings.filesHidden = !Settings.filesHidden;
            else if (ctrl && event.key === Qt.Key_N) win.newFolder();
            else if (ctrl && event.key === Qt.Key_L) address.edit();
            else if (ctrl && event.key === Qt.Key_F) search.forceActiveFocus();
            else event.accepted = false;
        }

        // Places
        Rectangle {
            width: 210
            height: parent.height
            color: Theme.deep
            Flickable {
                anchors.fill: parent
                anchors.margins: 12
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                contentWidth: width
                contentHeight: places.implicitHeight
                Column {
                    id: places
                    width: parent.width
                    spacing: 2
                    Heading { x: 12; height: 34; text: "Files" }
                    ListRow { width: places.width; icon: "pin"; text: "Home"; chosen: files.path === Config.home; onClicked: files.go(Config.home); folder: Config.home; onReceived: drop => files.receive(drop, Config.home) }
                    Repeater {
                        model: files.places
                        ListRow {
                            required property var modelData
                            width: places.width
                            icon: ({ DESKTOP: "screen", DOCUMENTS: "note", DOWNLOAD: "down", PICTURES: "image", VIDEOS: "play", MUSIC: "music" })[modelData.key] ?? "file"
                            text: modelData.path.split("/").pop()
                            chosen: files.path === modelData.path
                            onClicked: files.go(modelData.path)
                            folder: modelData.path
                            onReceived: drop => files.receive(drop, modelData.path)
                        }
                    }
                    ListRow { width: places.width; icon: "x"; text: "Trash"; chosen: files.inTrash; onClicked: files.go(files.trash); folder: files.trash; onReceived: drop => files.receive(drop, files.trash) }
                    ListRow { width: places.width; icon: "chip"; text: "Computer"; chosen: files.path === "/"; onClicked: files.go("/") }
                    Repeater {
                        model: files.drives
                        Item {
                            id: drive
                            required property var modelData
                            width: places.width
                            height: 38
                            ListRow {
                                width: parent.width
                                icon: "plug"
                                text: drive.modelData.name
                                note: drive.modelData.mount ? "" : "Open"
                                chosen: drive.modelData.mount !== "" && files.path.startsWith(drive.modelData.mount)
                                onClicked: files.openDrive(drive.modelData)
                                folder: drive.modelData.mount
                                onReceived: drop => files.receive(drop, drive.modelData.mount)
                            }
                            IconButton {
                                visible: drive.modelData.mount !== ""
                                anchors.right: parent.right
                                anchors.rightMargin: 4
                                anchors.verticalCenter: parent.verticalCenter
                                width: 28
                                height: 28
                                icon: "out"
                                iconSize: 14
                                onClicked: files.eject(drive.modelData)
                            }
                        }
                    }
                }
            }
        }

        // Toolbar
        Row {
            id: arrows
            x: 222
            y: 11
            IconButton { icon: "prev"; opacity: files.past.length > 0 ? 1 : 0.35; onClicked: files.back() }
            IconButton { icon: "next"; opacity: files.future.length > 0 ? 1 : 0.35; onClicked: files.forward() }
        }
        Rectangle {
            id: address
            property bool typing: false
            function edit() {
                typing = true;
                typed.text = files.path;
                typed.forceActiveFocus();
                typed.selectAll();
            }
            x: 298
            y: 10
            width: buttons.x - x - 10
            height: 36
            radius: 10
            clip: true
            color: Theme.deep
            // Click a part to go there, or the empty space to type.
            TapHandler { gesturePolicy: TapHandler.ReleaseWithinBounds; onTapped: address.edit() }
            Row {
                id: crumbs
                visible: !address.typing
                x: Math.min(4, parent.width - width - 4)
                height: parent.height
                Repeater {
                    model: {
                        if (files.inTrash)
                            return [{ name: "Trash", path: files.trash }];
                        const home = files.path === Config.home || files.path.startsWith(Config.home + "/");
                        const rest = (home ? files.path.slice(Config.home.length) : files.path).split("/").filter(p => p !== "");
                        const out = [{ name: home ? "Home" : "Computer", path: home ? Config.home : "/" }];
                        for (const p of rest)
                            out.push({ name: p, path: (out[out.length - 1].path === "/" ? "" : out[out.length - 1].path) + "/" + p });
                        return out;
                    }
                    TextButton {
                        required property var modelData
                        y: 3
                        height: 30
                        implicitWidth: Math.min(200, modelData.name.length * Theme.px(8) + 24)
                        size: 13
                        idle: "transparent"
                        text: modelData.name.length > 24 ? modelData.name.slice(0, 23) + "…" : modelData.name
                        onClicked: files.go(modelData.path)
                    }
                }
            }
            Field {
                id: typed
                visible: address.typing
                x: 14
                width: parent.width - 28
                height: parent.height
                font.pixelSize: Theme.px(14)
                onAccepted: {
                    files.goTyped(text);
                    keys.forceActiveFocus();
                }
                onActiveFocusChanged: if (!activeFocus) address.typing = false
                Keys.onEscapePressed: keys.forceActiveFocus()
            }
        }
        Row {
            id: buttons
            x: parent.width - width - 14
            y: 11
            spacing: 6
            Rectangle {
                width: 170
                height: 34
                radius: 10
                color: Theme.deep
                Icon { x: 10; anchors.verticalCenter: parent.verticalCenter; name: "search"; size: 15; color: Theme.dim }
                Field {
                    id: search
                    x: 34
                    width: parent.width - 42
                    height: parent.height
                    font.pixelSize: Theme.px(14)
                    hint: "Search here"
                    onTextChanged: files.filter = text
                    onAccepted: keys.forceActiveFocus()
                    Keys.onEscapePressed: {
                        text = "";
                        keys.forceActiveFocus();
                    }
                }
                Connections {
                    target: files
                    function onMoved() { search.text = ""; }
                }
            }
            IconButton { icon: "plus"; onClicked: win.newFolder() }
            IconButton { icon: win.rows ? "grid" : "note"; onClicked: Settings.filesList = !Settings.filesList }
            IconButton { icon: "x"; iconSize: 15; onClicked: Ui.filesWindow = false }
        }

        // Column names, for the list
        Row {
            id: columns
            x: 222
            y: 54
            width: parent.width - 236
            height: win.rows ? 30 : 0
            visible: win.rows
            Repeater {
                model: [{ name: "Name", key: "name", wide: columns.width - 270 }, { name: "Size", key: "size", wide: 110 }, { name: "Date", key: "date", wide: 160 }]
                Press {
                    id: column
                    required property var modelData
                    width: modelData.wide
                    height: 28
                    onClicked: {
                        if (files.order === modelData.key)
                            files.backwards = !files.backwards;
                        else {
                            files.order = modelData.key;
                            files.backwards = false;
                        }
                    }
                    Label {
                        anchors.fill: parent
                        leftPadding: 12
                        rightPadding: 12
                        horizontalAlignment: column.modelData.key === "name" ? Text.AlignLeft : Text.AlignRight
                        font.pixelSize: Theme.px(13)
                        text: column.modelData.name + (files.order === column.modelData.key ? (files.backwards ? " ↑" : " ↓") : "")
                        color: files.order === column.modelData.key ? Theme.text : Theme.dim
                    }
                }
            }
        }

        // The files
        Item {
            x: 222
            y: columns.y + columns.height
            width: parent.width - 236
            height: parent.height - y - 38
            Item {
                anchors.fill: parent
                TapHandler {
                    gesturePolicy: TapHandler.ReleaseWithinBounds
                    onTapped: {
                        files.picked = {};
                        keys.forceActiveFocus();
                    }
                }
                TapHandler {
                    acceptedButtons: Qt.RightButton
                    gesturePolicy: TapHandler.ReleaseWithinBounds
                    onTapped: point => win.emptyMenu(point.scenePosition.x, point.scenePosition.y)
                }
            }
            // Dropping on the empty part puts it in the folder you are looking at.
            DropArea {
                id: here
                anchors.fill: parent
                enabled: !files.inTrash
                onEntered: drag => { if (!drag.hasUrls) drag.accepted = false; }
                onDropped: drop => files.receive(drop, files.path)
            }
            Rectangle {
                anchors.fill: parent
                visible: here.containsDrag
                radius: 14
                color: Qt.alpha(Theme.accent, 0.06)
                border.width: 2
                border.color: Qt.alpha(Theme.accent, 0.5)
            }
            GridView {
                id: view
                property real keep: 0
                readonly property int across: Math.max(1, Math.floor(width / 118))
                anchors.fill: parent
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                cellWidth: win.rows ? width : width / across
                cellHeight: win.rows ? 38 : 124
                model: files.entries
                onMovementEnded: keep = contentY
                delegate: FileItem {
                    required property var modelData
                    required property int index
                    width: view.cellWidth
                    height: view.cellHeight
                    entry: modelData
                    row: win.rows
                    picked: files.picked[modelData.path] ?? false
                    faded: FileJobs.held?.move ? FileJobs.held.paths.includes(modelData.path) : false
                    onChosen: how => {
                        files.pick(index, how);
                        keys.forceActiveFocus();
                    }
                    onOpened: files.open(modelData)
                    // Dragging a picked file takes everything that is picked.
                    carried: files.inTrash ? null : () => picked ? files.chosen.map(e => e.path) : [modelData.path]
                    onReceived: drop => files.receive(drop, modelData.path)
                    onMenu: (x, y) => {
                        if (!picked)
                            files.pick(index, "one");
                        win.itemMenu(x, y);
                    }
                }
            }
            Label {
                anchors.centerIn: parent
                visible: files.entries.length === 0
                text: files.filter !== "" ? "Nothing here matches." : files.inTrash ? "The Trash is empty." : "This folder is empty."
                color: Theme.dim
            }
        }

        // Status line
        Label {
            x: 234
            y: parent.height - 34
            width: parent.width - 420
            height: 28
            font.pixelSize: Theme.px(13)
            text: FileJobs.busy ? FileJobs.what + "..." : FileJobs.problem !== "" ? FileJobs.problem
                : files.chosen.length > 0 ? files.chosen.length + " selected" + (files.chosen.some(e => !e.folder) ? ", " + Logic.size(files.chosen.reduce((sum, e) => sum + e.size, 0)) : "")
                : files.entries.length + (files.entries.length === 1 ? " item" : " items")
            color: !FileJobs.busy && FileJobs.problem !== "" ? Theme.warn : Theme.dim
            elide: Text.ElideRight
        }
        Label {
            anchors.right: parent.right
            anchors.rightMargin: 24
            y: parent.height - 34
            height: 28
            visible: files.free > 0
            font.pixelSize: Theme.px(13)
            text: Logic.size(files.free) + " free"
            color: Theme.dim
        }

        // Right-click menu
        Item {
            id: menu
            anchors.fill: parent
            visible: false
            function show(x, y) {
                box.x = Math.min(x, width - box.width - 8);
                box.y = Math.min(y, height - win.choices.length * 38 - 20);
                visible = true;
            }
            TapHandler {
                acceptedButtons: Qt.LeftButton | Qt.RightButton
                gesturePolicy: TapHandler.ReleaseWithinBounds
                onTapped: menu.visible = false
            }
            Rectangle {
                id: box
                width: 230
                height: options.implicitHeight + 12
                radius: 14
                color: Theme.deep
                border.width: 1
                border.color: Theme.raised
                Column {
                    id: options
                    x: 6
                    y: 6
                    width: parent.width - 12
                    Repeater {
                        model: win.choices
                        ListRow {
                            required property var modelData
                            width: options.width
                            icon: modelData.icon
                            text: modelData.text
                            onClicked: {
                                menu.visible = false;
                                modelData.run();
                            }
                        }
                    }
                }
            }
        }

        // Names and confirmations
        Rectangle {
            anchors.fill: parent
            visible: win.question !== null
            color: Qt.alpha("#000000", 0.45)
            TapHandler { gesturePolicy: TapHandler.ReleaseWithinBounds; onTapped: win.settle() }
            WheelHandler {}
            Rectangle {
                anchors.centerIn: parent
                width: 420
                height: sheet.implicitHeight + 40
                radius: 18
                color: Theme.panel
                TapHandler { gesturePolicy: TapHandler.ReleaseWithinBounds }
                Column {
                    id: sheet
                    x: 20
                    y: 20
                    width: parent.width - 40
                    spacing: 14
                    Label {
                        width: parent.width
                        wrapMode: Text.Wrap
                        font.pixelSize: Theme.px(15)
                        font.weight: Font.Bold
                        text: win.question?.title ?? ""
                    }
                    Rectangle {
                        visible: (win.question?.hint ?? "") !== ""
                        width: parent.width
                        height: 46
                        radius: 12
                        color: Theme.deep
                        Field {
                            id: answer
                            x: 14
                            width: parent.width - 28
                            height: parent.height
                            hint: win.question?.hint ?? ""
                            onAccepted: win.confirm()
                            Keys.onEscapePressed: win.settle()
                        }
                    }
                    Row {
                        anchors.right: parent.right
                        spacing: 8
                        TextButton { text: "Cancel"; idle: "transparent"; onClicked: win.settle() }
                        TextButton { text: win.question?.button ?? ""; active: true; onClicked: win.confirm() }
                    }
                }
            }
        }
    }
}
