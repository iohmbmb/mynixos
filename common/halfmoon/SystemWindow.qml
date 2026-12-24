import QtQuick
import Quickshell

// Updates, and the versions you can go back to.
FloatingWindow {
    id: win
    title: "Halfmoon System"
    implicitWidth: 720
    implicitHeight: 780
    minimumSize: Qt.size(560, 440)
    color: Theme.panel
    onVisibleChanged: if (!visible) Ui.systemWindow = false
    onClosed: Ui.systemWindow = false
    Component.onCompleted: Versions.look()

    property int opened: 0             // the version whose changes are showing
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
    IconButton { anchors.right: parent.right; anchors.rightMargin: 22; y: 14; width: 40; height: 40; icon: "x"; iconSize: 15; onClicked: Ui.systemWindow = false }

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
                visible: Versions.busy !== ""
                icon: "restart"
                title: Versions.busy + " is running"
                note: "It runs in its own terminal. You get a message when it is done"
            }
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
            Heading { height: 36; verticalAlignment: Text.AlignBottom; text: "Versions" }
            Repeater {
                model: Versions.list.slice(0, 30)
                Rectangle {
                    id: one
                    required property var modelData
                    required property int index
                    readonly property bool here: modelData.number === Versions.now
                    readonly property bool open: win.opened === modelData.number
                    readonly property bool first: index === Versions.list.length - 1
                    readonly property var changes: Versions.changes[modelData.number]
                    width: page.width
                    height: 58 + (open ? inside.implicitHeight + 14 : 0)
                    radius: 14
                    color: Theme.deep
                    border.width: here ? 2 : 0
                    border.color: Theme.accent
                    Label { x: 16; y: 9; text: "Version " + one.modelData.number + (one.here ? ", in use" : ""); font.weight: Font.Bold }
                    Label { x: 16; y: 30; width: parent.width - keys.width - 40; elide: Text.ElideRight; font.pixelSize: Theme.px(13); color: Theme.dim
                        text: win.day(one.modelData.date) + (one.modelData.kernel ? ", Linux " + one.modelData.kernel : "") }
                    Row {
                        id: keys
                        anchors.right: parent.right
                        anchors.rightMargin: 12
                        y: 11
                        spacing: 6
                        TextButton { visible: !one.first; size: 13; text: one.open ? "Close" : "What changed"
                            onClicked: { win.opened = one.open ? 0 : one.modelData.number; if (win.opened) Versions.compare(win.opened); } }
                        TextButton { visible: !one.here && Versions.busy === ""; size: 13; active: win.sure === "v" + one.modelData.number; text: active ? "Sure?" : "Use this one"
                            onClicked: win.confirm("v" + one.modelData.number, () => Versions.back(one.modelData.number)) }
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
                    + "Old versions keep their programs on the disk. Once removed, you cannot go back to them."
            }
            Flow {
                width: parent.width
                spacing: 8
                visible: Versions.busy === ""
                Repeater {
                    model: [10, 5, 3]
                    TextButton {
                        required property int modelData
                        height: 40
                        active: win.sure === "clean" + modelData
                        text: active ? "Sure? The older ones go" : "Keep the last " + modelData
                        onClicked: win.confirm("clean" + modelData, () => Versions.clean(modelData))
                    }
                }
            }
        }
    }
}
