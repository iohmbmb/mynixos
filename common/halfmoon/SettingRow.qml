import QtQuick
import "lib/settings.js" as Check

// One line of the Settings page. What it is comes from SettingsPage.qml:
//   switch  on or off               pick   one of a few
//   text    something you type      level  a bar
//   town    where you are           go     opens another page
Rectangle {
    id: root

    property var row: ({ kind: "", title: "" })
    property bool tagged: false        // found by searching, so it says where it belongs
    readonly property var now: row.get ? row.get() : undefined
    readonly property bool changed: row.keys ? row.keys.some(k => Config.isMine(k)) : false

    height: page.implicitHeight + 26
    radius: 14
    color: Theme.deep

    Column {
        id: page
        x: 16
        y: 13
        width: parent.width - 32
        spacing: 10
        Item {
            width: parent.width
            height: Math.max(26, words.implicitHeight)
            Column {
                id: words
                width: parent.width - side.width - 14
                spacing: 3
                Label { width: parent.width; text: (root.tagged ? root.row.group + ": " : "") + root.row.title; font.weight: Font.DemiBold; elide: Text.ElideRight }
                Label { width: parent.width; visible: text !== ""; wrapMode: Text.WordWrap; font.pixelSize: Theme.px(13); color: Theme.dim; text: root.row.note ?? "" }
            }
            Row {
                id: side
                anchors.right: parent.right
                spacing: 10
                // Back to what config.json says, or the usual
                TextButton { visible: root.changed; height: 28; size: 13; text: "Undo"; onClicked: Config.forget(root.row.keys.concat(root.row.kind === "town" ? ["town"] : [])) }
                Toggle { visible: root.row.kind === "switch"; on: root.now === true; onFlipped: root.row.set(!root.now) }
                TextButton { visible: root.row.kind === "go"; height: 34; text: root.row.button ?? "Open"; onClicked: root.row.run() }
            }
        }

        Flow {
            width: parent.width
            visible: root.row.kind === "pick"
            spacing: 8
            Repeater {
                // A value from config.json that is not in the list is shown too.
                model: root.row.kind !== "pick" ? [] : root.row.choices.some(c => c[0] === root.now) ? root.row.choices : [[root.now, String(root.now)]].concat(root.row.choices)
                TextButton {
                    required property var modelData
                    height: 38
                    size: 13
                    active: root.now === modelData[0]
                    text: modelData[1]
                    onClicked: root.row.set(modelData[0])
                }
            }
        }

        Track {
            visible: root.row.kind === "level"
            width: parent.width
            height: 26
            color: Theme.raised
            wheel: false
            value: root.row.kind === "level" ? root.now : 0
            onMoved: v => root.row.set(v)
        }

        // Typed text is only used once you press Enter or Save.
        Item {
            width: parent.width
            height: 42
            visible: root.row.kind === "text" || root.row.kind === "town"
            Rectangle {
                width: parent.width - (save.visible ? save.width + 8 : 0)
                height: parent.height
                radius: 12
                color: Theme.raised
                Field {
                    id: field
                    x: 14
                    width: parent.width - 28
                    height: parent.height
                    maximumLength: 500
                    hint: root.row.hint ?? ""
                    onAccepted: root.keep()
                    text: root.shown
                    onTextEdited: {
                        root.typed = text !== root.shown;
                        root.problem = "";
                        root.found = [];
                    }
                }
            }
            TextButton {
                id: save
                anchors.right: parent.right
                height: parent.height
                visible: root.typed
                active: true
                text: root.row.kind === "town" ? (root.busy ? "Searching" : "Find") : "Save"
                onClicked: root.keep()
            }
        }
        Label { width: parent.width; visible: root.problem !== ""; wrapMode: Text.WordWrap; font.pixelSize: Theme.px(13); color: Theme.warn; text: root.problem }
        Flow {
            width: parent.width
            visible: root.found.length > 0
            spacing: 8
            Repeater {
                model: root.found
                TextButton {
                    required property var modelData
                    height: 38
                    size: 13
                    text: modelData.name + (modelData.where !== "" ? ", " + modelData.where : "")
                    onClicked: root.settle(modelData.name, modelData)
                }
            }
        }
    }

    property string problem: ""
    property var found: []
    property bool busy: false
    readonly property string shown: (row.kind === "text" || row.kind === "town") && now !== undefined ? String(now) : ""
    property bool typed: false         // something in the box is not saved yet
    function reset() {
        field.text = shown;
        typed = false;
    }
    onShownChanged: reset()

    function keep() {
        problem = "";
        if (!typed)
            return;
        if (row.kind === "town") {
            search();
            return;
        }
        const r = row.check ? row.check(field.text) : { value: field.text.trim() };
        if (r.error) {
            problem = r.error;
            return;
        }
        row.set(r.value);
        reset();
    }
    function settle(name, at) {
        found = [];
        Config.change("latitude", at.latitude);
        Config.change("longitude", at.longitude);
        Settings.config = Object.assign({}, Settings.config, { town: name });
        reset();
    }
    function search() {
        const spot = Check.spot(field.text);
        if (spot) {
            settle("", spot);
            return;
        }
        if (busy || field.text.trim().length < 2)
            return;
        busy = true;
        const r = new XMLHttpRequest();
        r.onreadystatechange = () => {
            if (r.readyState !== XMLHttpRequest.DONE)
                return;
            busy = false;
            if (r.status !== 200) {
                problem = "The search did not answer. You can also type the coordinates, such as 48.85, 2.35";
                return;
            }
            found = Check.towns(r.responseText);
            if (found.length === 0)
                problem = "No town by that name. You can also type the coordinates, such as 48.85, 2.35";
        };
        r.open("GET", "https://geocoding-api.open-meteo.com/v1/search?count=6&name=" + encodeURIComponent(field.text.trim()));
        r.send();
    }
}
