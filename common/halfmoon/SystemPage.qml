import QtQuick
import Quickshell

// Updates, and the versions you can go back to.
Item {
    id: win
    Component.onCompleted: Versions.look()

    property int opened: 0             // the version whose changes are showing
    property bool choosing: false      // picking versions to remove
    property var chosen: []
    readonly property var old: Versions.list.map(v => v.number).filter(n => n !== Versions.now)
    readonly property var going: chosen.filter(n => old.includes(n))
    function choose(yes) {
        choosing = yes;
        chosen = [];
        opened = 0;
        sure = "";
    }
    function tick(n) {
        sure = "";
        chosen = chosen.includes(n) ? chosen.filter(x => x !== n) : chosen.concat([n]);
    }
    property string sure: ""           // the button that waits for a second click
    function day(seconds) { return seconds > 0 ? new Date(seconds * 1000).toLocaleDateString(Qt.locale("en_GB"), "d MMMM yyyy") : "unknown"; }
    function ago(seconds) {
        const d = Math.floor((Date.now() / 1000 - seconds) / 86400);
        return d < 1 ? "from today" : d === 1 ? "a day old" : d + " days old";
    }
    function gb(bytes) { return (bytes / 1e9).toFixed(0) + " GB"; }
    function confirm(name, run) {
        if (sure === name) {
            sure = "";
            run();
        } else {
            sure = name;
            unsure.restart();
        }
    }
    Timer { id: unsure; interval: 5000; onTriggered: win.sure = "" }

    Heading { x: 24; y: 14; height: 40; text: "System" }

    Flickable {
        x: 22
        y: 62
        width: parent.width - 44
        height: parent.height - y
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        contentWidth: width
        contentHeight: page.implicitHeight + 24
        Column {
            id: page
            width: parent.width
            spacing: 8

            Card {
                width: parent.width
                visible: Tools.working !== ""
                icon: "restart"
                title: Versions.busy + " is running"
                note: "It runs in its own terminal. You get a message when it is done"
            }
            Rectangle {
                width: parent.width
                height: 62
                visible: Versions.job !== "" && Tools.working === ""
                radius: 12
                color: Theme.deep
                Icon { x: 14; y: 13; name: "restart"; size: 20 }
                Label { x: 48; y: 13; width: parent.width - 62; elide: Text.ElideRight; font.weight: Font.Bold; text: Versions.job }
                Rectangle {
                    id: rail
                    x: 14
                    y: 44
                    width: parent.width - 28
                    height: 6
                    radius: 3
                    clip: true
                    color: Theme.raised
                    Rectangle {
                        id: runner
                        width: parent.width * 0.35
                        height: parent.height
                        radius: 3
                        color: Theme.accent
                        SequentialAnimation {
                            running: Versions.job !== "" && win.visible
                            loops: Animation.Infinite
                            NumberAnimation { target: runner; property: "x"; from: 0; to: rail.width * 0.65; duration: 1100; easing.type: Easing.InOutSine }
                            NumberAnimation { target: runner; property: "x"; from: rail.width * 0.65; to: 0; duration: 1100; easing.type: Easing.InOutSine }
                        }
                    }
                }
            }
            Card { width: parent.width; visible: Versions.done !== ""; icon: "flake"; title: Versions.done; note: "Version " + Versions.now + " is in use" }
            Label { width: parent.width; visible: Versions.failed !== ""; wrapMode: Text.WordWrap; color: Theme.warn; text: Versions.failed }
            Card {
                width: parent.width
                visible: Versions.restart && Versions.busy === ""
                icon: "power"
                title: "Restart to finish an update"
                note: "The new kernel only runs after a restart"
                button: win.sure === "restart" ? "Sure?" : "Restart"
                onPressed: win.confirm("restart", () => Tools.power("reboot"))
            }

            // Updates
            Rectangle {
                width: parent.width
                height: news.implicitHeight + 32
                radius: 16
                color: Theme.deep
                Column {
                    id: news
                    x: 16
                    y: 16
                    width: parent.width - 32
                    spacing: 10
                    Label {
                        width: parent.width
                        wrapMode: Text.WordWrap
                        font.pixelSize: Theme.px(17)
                        font.weight: Font.Bold
                        text: Versions.looking ? "Looking for updates..."
                            : Versions.newer === null ? (Versions.current ? "NixOS " + Versions.current.name : "Your system")
                            : Versions.newer.length === 0 ? "Everything is up to date" : Versions.newer.length === 1 ? "One update" : Versions.newer.length + " updates"
                    }
                    Label { width: parent.width; visible: Versions.problem !== ""; wrapMode: Text.WordWrap; color: Theme.warn; text: Versions.problem }
                    Repeater {
                        model: Versions.newer !== null && Versions.newer.length > 0 ? Versions.newer : Versions.inputs
                        Item {
                            id: input
                            required property var modelData
                            width: news.width
                            height: 26
                            Label { height: parent.height; width: parent.width * 0.4; text: input.modelData.name; font.weight: Font.DemiBold; elide: Text.ElideRight }
                            Label {
                                anchors.right: parent.right
                                height: parent.height
                                color: Theme.dim
                                text: input.modelData.to === undefined ? win.ago(input.modelData.date)
                                    : (input.modelData.from > 0 ? win.day(input.modelData.from) + " to " : "New, ") + win.day(input.modelData.to)
                            }
                        }
                    }
                    Label {
                        width: parent.width
                        visible: Versions.known && Versions.folder === ""
                        wrapMode: Text.WordWrap
                        color: Theme.warn
                        text: "Your configuration was not found. Put its folder in ~/.config/halfmoon/config.json, as \"flake\": \"~/.config/nixos\"."
                    }
                    Flow {
                        width: parent.width
                        spacing: 8
                        TextButton { height: 40; visible: Versions.folder !== ""; enabled: !Versions.looking; opacity: enabled ? 1 : 0.5; text: "Look for updates"; onClicked: Versions.check() }
                        TextButton { height: 40; visible: Versions.busy === "" && (Versions.newer ?? []).length > 0; active: true; text: "Update now"; onClicked: Versions.update() }
                        TextButton { height: 40; visible: Versions.busy === ""; text: "Only rebuild"; onClicked: Versions.rebuild() }
                    }
                    Label {
                        width: parent.width
                        visible: Versions.folder !== ""
                        wrapMode: Text.WordWrap
                        font.pixelSize: Theme.px(13)
                        color: Theme.dim
                        text: "An update changes one file in " + Versions.folder.replace(Config.home, "~") + ": flake.lock. If the update fails, the file goes back to what it was. Commit it afterwards to have the same versions on your other computer."
                    }
                }
            }

            // Versions
            Item {
                width: parent.width
                height: 46
                Heading { height: parent.height; text: win.choosing ? "Which ones should go?" : "Versions" }
                Row {
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 6
                    visible: win.old.length > 0 && Versions.busy === ""
                    TextButton { visible: win.choosing; size: 13; text: win.going.length === win.old.length ? "None" : "All old ones"
                        onClicked: { win.sure = ""; win.chosen = win.going.length === win.old.length ? [] : win.old; } }
                    TextButton { size: 13; text: win.choosing ? "Cancel" : "Remove versions"; onClicked: win.choose(!win.choosing) }
                    TextButton {
                        visible: win.choosing && win.going.length > 0
                        size: 13
                        active: true
                        text: "Remove " + win.going.length
                        onClicked: {
                            const numbers = win.going;
                            win.choose(false);
                            Versions.remove(numbers);
                        }
                    }
                }
            }
            Repeater {
                model: win.choosing ? Versions.list : Versions.list.slice(0, 30)
                Rectangle {
                    id: one
                    required property var modelData
                    required property int index
                    readonly property bool here: modelData.number === Versions.now
                    readonly property bool open: win.opened === modelData.number
                    readonly property bool ticked: win.choosing && win.going.includes(modelData.number)
                    readonly property real indent: win.choosing ? 48 : 16
                    readonly property bool first: index === Versions.list.length - 1
                    readonly property var changes: Versions.changes[modelData.number]
                    width: page.width
                    height: 58 + (open ? inside.implicitHeight + 14 : 0)
                    radius: 14
                    color: Theme.deep
                    border.width: here || ticked ? 2 : 0
                    border.color: ticked ? Theme.warn : Theme.accent
                    HoverHandler { enabled: win.choosing && !one.here; cursorShape: Qt.PointingHandCursor }
                    TapHandler { enabled: win.choosing && !one.here; gesturePolicy: TapHandler.ReleaseWithinBounds; onTapped: win.tick(one.modelData.number) }
                    Rectangle {
                        visible: win.choosing && !one.here
                        x: 16
                        y: 19
                        width: 20
                        height: 20
                        radius: 6
                        color: one.ticked ? Theme.warn : "transparent"
                        border.width: one.ticked ? 0 : 2
                        border.color: Theme.off
                        Icon { anchors.centerIn: parent; visible: one.ticked; name: "x"; size: 12; color: Theme.ink }
                    }
                    Label { x: one.indent; y: 9; text: "Version " + one.modelData.number + (one.here ? ", in use" : ""); font.weight: Font.Bold }
                    Label { x: one.indent; y: 30; width: parent.width - keys.width - x - 24; elide: Text.ElideRight; font.pixelSize: Theme.px(13); color: Theme.dim
                        text: win.day(one.modelData.date) + (one.modelData.kernel ? ", Linux " + one.modelData.kernel : "") }
                    Row {
                        id: keys
                        visible: !win.choosing
                        anchors.right: parent.right
                        anchors.rightMargin: 12
                        y: 11
                        spacing: 6
                        TextButton { visible: !one.first; size: 13; text: one.open ? "Close" : "What changed"
                            onClicked: { win.opened = one.open ? 0 : one.modelData.number; if (win.opened) Versions.compare(win.opened); } }
                        TextButton { visible: !one.here && Versions.busy === ""; size: 13; text: "Use this one"
                            onClicked: Versions.back(one.modelData.number) }
                    }
                    Column {
                        id: inside
                        visible: one.open
                        x: 16
                        y: 56
                        width: parent.width - 32
                        Label { visible: one.changes === undefined; height: 28; color: Theme.dim; text: Versions.comparing === one.modelData.number ? "Comparing..." : "Waiting..." }
                        Label { visible: one.changes !== undefined && one.changes.length === 0; height: 28; color: Theme.dim; text: "Only settings changed, or packages were rebuilt" }
                        Repeater {
                            model: one.open ? (one.changes ?? []).slice(0, 40) : []
                            Item {
                                id: change
                                required property var modelData
                                width: inside.width
                                height: 24
                                Label { width: parent.width * 0.4; height: parent.height; text: change.modelData.name; elide: Text.ElideRight }
                                Label { anchors.right: parent.right; width: parent.width * 0.58; height: parent.height; horizontalAlignment: Text.AlignRight; elide: Text.ElideMiddle; font.pixelSize: Theme.px(13); color: Theme.dim
                                    text: change.modelData.kind === "new" ? "New, " + change.modelData.to : change.modelData.kind === "gone" ? "Removed" : change.modelData.from + " to " + change.modelData.to }
                            }
                        }
                        Label { visible: (one.changes ?? []).length > 40; height: 26; color: Theme.dim; text: "And " + ((one.changes ?? []).length - 40) + " more" }
                    }
                }
            }

            // Cleaning up
            Heading { height: 36; verticalAlignment: Text.AlignBottom; text: "Clean up" }
            Label {
                width: parent.width
                wrapMode: Text.WordWrap
                color: Theme.dim
                text: (Versions.facts.size > 0 ? win.gb(Versions.facts.free) + " free of " + win.gb(Versions.facts.size) + ". " : "")
                    + "Old versions keep their programs on the disk. Once removed, you cannot go back to them. To choose them yourself, use Remove versions above."
            }
            Flow {
                width: parent.width
                spacing: 8
                visible: Versions.busy === "" && !win.choosing
                Repeater {
                    model: [10, 5, 3]
                    TextButton {
                        required property int modelData
                        height: 40
                        text: "Keep the last " + modelData
                        onClicked: Versions.clean(modelData)
                    }
                }
            }
        }
    }
}
