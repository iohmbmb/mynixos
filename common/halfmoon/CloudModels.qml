import QtQuick
import Quickshell
import "lib/logic.js" as Logic

// Picks a cloud service, keeps its key and lists its models.
Item {
    id: root
    signal chosen()

    property string service: Settings.cloud !== "" ? Settings.cloud : Cloud.saved[0] ?? "mistral"
    readonly property var info: Cloud.find(service)
    readonly property bool hasKey: Cloud.saved.includes(service)
    readonly property var all: Cloud.lists[service] ?? []
    property bool sure: false
    readonly property var shown: {
        const words = search.text.toLowerCase().split(/\s+/);
        return all.filter(m => words.every(w => m.name.toLowerCase().includes(w)));
    }
    function pick(id) {
        service = id;
        key.text = "";
        search.text = "";
        sure = false;
        Cloud.problem = "";
        look();
    }
    function look() {
        if (visible && hasKey && !Cloud.lists[service] && Cloud.looking === "")
            Cloud.look(service);
    }
    onVisibleChanged: {
        key.text = "";
        look();
    }
    function save() {
        if (service === "other") {
            const url = Logic.cloudAddress(address.text);
            if (url === "") {
                Cloud.problem = "The address must start with https://";
                return;
            }
            Settings.cloudUrl = url;
        }
        Cloud.save(service, key.text);
        key.text = "";
    }

    Flow {
        id: names
        width: parent.width
        spacing: 6
        Repeater {
            model: Cloud.services
            TextButton {
                required property var modelData
                height: 34
                size: 13
                active: root.service === modelData.id
                text: modelData.name
                onClicked: root.pick(modelData.id)
            }
        }
    }

    // No key yet
    Column {
        y: names.height + 14
        width: parent.width
        spacing: 10
        visible: !root.hasKey
        Label {
            width: parent.width
            wrapMode: Text.WordWrap
            lineHeight: 1.2
            color: Theme.dim
            text: root.service === "other" ? "Any service that speaks the OpenAI language. Give its address, usually ending in /v1, and a key."
                : "Needs a key from " + root.info.name + ". Use through a key is usually paid by the amount, apart from any subscription you have there."
        }
        TextButton { visible: root.info.page !== ""; height: 36; size: 13; text: "Get a key"; onClicked: Quickshell.execDetached(["xdg-open", root.info.page]) }
        Rectangle {
            visible: root.service === "other"
            width: parent.width
            height: 46
            radius: 14
            color: Theme.deep
            Field { id: address; x: 14; width: parent.width - 28; height: parent.height; text: Settings.cloudUrl; hint: "https://example.com/v1" }
        }
        Rectangle {
            width: parent.width
            height: 46
            radius: 14
            color: Theme.deep
            Field { id: key; x: 14; width: parent.width - 28; height: parent.height; echoMode: TextInput.Password; hint: "Paste the key"; onAccepted: root.save() }
        }
        TextButton { height: 40; active: key.text !== ""; text: "Save the key"; onClicked: root.save() }
        Label {
            width: parent.width
            wrapMode: Text.WordWrap
            font.pixelSize: Theme.px(12)
            color: Theme.dim
            text: "The key stays on this computer, in a file only you can open. It is sent to this service and nowhere else."
        }
    }

    // Its models
    Rectangle {
        id: box
        y: names.height + 14
        width: parent.width
        height: 42
        radius: 14
        color: Theme.deep
        visible: root.hasKey
        Field { id: search; x: 14; width: parent.width - 28; height: parent.height; hint: root.all.length > 0 ? "Search " + root.all.length + " models" : Cloud.looking !== "" ? "Asking " + root.info.name + "..." : "No list yet" }
    }
    ListView {
        y: box.y + box.height + 8
        width: parent.width
        height: parent.height - y - options.implicitHeight - 12
        visible: root.hasKey
        clip: true
        spacing: 6
        boundsBehavior: Flickable.StopAtBounds
        model: root.hasKey ? root.shown : []
        delegate: Press {
            id: one
            required property var modelData
            readonly property var can: modelData.can
            width: ListView.view.width
            height: can ? 56 : 42
            radius: 14
            idle: Ollama.cloud && Cloud.service === root.service && Cloud.model === modelData.name ? Theme.raised : Theme.deep
            onClicked: {
                Ollama.toPlace(root.service, modelData.name);
                root.chosen();
            }
            Label { x: 14; y: one.can ? 9 : 0; width: parent.width - 28; height: one.can ? 20 : parent.height; text: one.modelData.name; font.weight: Font.Bold; elide: Text.ElideMiddle }
            Label { x: 14; y: 31; visible: !!one.can; font.pixelSize: Theme.px(12); color: Theme.dim; text: !one.can ? "" : one.can.includes("tools") ? (one.can.includes("vision") ? "Does things, sees pictures" : "Does things") : one.can.includes("vision") ? "Sees pictures" : "Only talks" }
        }
    }
    Column {
        id: options
        anchors.bottom: parent.bottom
        width: parent.width
        spacing: 10
        Label { width: parent.width; visible: Cloud.problem !== ""; wrapMode: Text.WordWrap; maximumLineCount: 5; elide: Text.ElideRight; font.pixelSize: Theme.px(13); color: Theme.warn; text: Cloud.problem }
        ToggleRow { width: parent.width; visible: root.hasKey; text: "May see my calendar, files, memory"; on: Settings.cloudLooks; onFlipped: Settings.cloudLooks = !Settings.cloudLooks }
        ToggleRow { width: parent.width; visible: root.hasKey; text: "Use its skills"; on: Settings.skills; onFlipped: Settings.skills = !Settings.skills }
        Row {
            visible: root.hasKey
            spacing: 8
            TextButton { height: 34; size: 13; text: "Refresh"; onClicked: Cloud.look(root.service) }
            TextButton {
                height: 34
                size: 13
                active: root.sure
                text: root.sure ? "Sure?" : "Remove the key"
                onClicked: {
                    if (root.sure)
                        Cloud.forget(root.service);
                    root.sure = !root.sure;
                }
            }
        }
        Label {
            width: parent.width
            visible: root.hasKey
            wrapMode: Text.WordWrap
            font.pixelSize: Theme.px(12)
            color: Theme.dim
            readonly property var p: Ollama.pace?.cloud ? Ollama.pace : null
            text: "What you type, drop or show goes to " + root.info.name + "." + (p && p.read > 0 ? " Last answer: " + p.read + " tokens read, " + p.wrote + " written, " + p.took.toFixed(1) + " s." : "")
        }
    }
}
