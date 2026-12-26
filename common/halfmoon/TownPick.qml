import QtQuick
import "lib/settings.js" as Check

// The place the weather is for. Click it to go elsewhere.
Column {
    id: root
    property bool open: false
    property bool busy: false
    property string problem: ""
    property var found: []
    spacing: 8

    Press {
        visible: !root.open
        width: name.implicitWidth + 58
        height: 34
        onClicked: {
            root.open = true;
            field.text = "";
            field.forceActiveFocus();
        }
        Icon { x: 4; anchors.verticalCenter: parent.verticalCenter; name: "pin"; size: 17 }
        Label { id: name; x: 30; height: parent.height; font.weight: Font.Bold; text: Config.town }
        Icon { anchors.right: parent.right; anchors.rightMargin: 8; anchors.verticalCenter: parent.verticalCenter; name: "down"; size: 13; color: Theme.dim }
    }
    Rectangle {
        visible: root.open
        width: parent.width
        height: 42
        radius: 12
        color: Theme.deep
        Icon { x: 13; anchors.verticalCenter: parent.verticalCenter; name: "search"; size: 16 }
        Field {
            id: field
            x: 40
            width: parent.width - 82
            height: parent.height
            hint: "Which town?"
            onTextEdited: {
                root.problem = "";
                wait.restart();
            }
            onAccepted: root.found.length > 0 && !wait.running ? root.settle(root.found[0].name, root.found[0]) : root.search()
            Keys.onEscapePressed: root.close()
        }
        IconButton { anchors.right: parent.right; anchors.rightMargin: 4; anchors.verticalCenter: parent.verticalCenter; icon: "x"; iconSize: 13; onClicked: root.close() }
    }
    // It asks once you stop typing.
    Timer { id: wait; interval: 450; onTriggered: root.search() }
    Repeater {
        model: root.open ? root.found : []
        Press {
            id: one
            required property var modelData
            width: root.width
            height: 40
            onClicked: root.settle(modelData.name, modelData)
            Label { id: called; x: 12; height: parent.height; text: one.modelData.name }
            Label { x: called.implicitWidth + 24; width: parent.width - x - 8; height: parent.height; elide: Text.ElideRight; font.pixelSize: Theme.px(13); color: Theme.dim; text: one.modelData.where }
        }
    }
    Label { width: parent.width; visible: root.open && root.problem !== ""; wrapMode: Text.WordWrap; font.pixelSize: Theme.px(13); color: Theme.warn; text: root.problem }

    function close() {
        open = false;
        found = [];
        problem = "";
        wait.stop();
    }
    function settle(name, at) {
        Settings.config = Object.assign({}, Settings.config, { latitude: at.latitude, longitude: at.longitude, town: name });
        close();
    }
    function search() {
        wait.stop();
        const typed = field.text.trim();
        const spot = Check.spot(typed);
        if (spot) {
            settle("", spot);
            return;
        }
        if (typed.length < 2) {
            found = [];
            return;
        }
        if (busy) {
            wait.restart();
            return;
        }
        busy = true;
        const r = new XMLHttpRequest();
        r.onreadystatechange = () => {
            if (r.readyState !== XMLHttpRequest.DONE)
                return;
            busy = false;
            if (!open)
                return;
            found = r.status === 200 ? Check.towns(r.responseText) : [];
            problem = r.status !== 200 ? "The search did not answer. Coordinates work too, such as 48.85, 2.35" : found.length === 0 ? "No town by that name." : "";
        };
        r.open("GET", "https://geocoding-api.open-meteo.com/v1/search?count=6&name=" + encodeURIComponent(typed));
        r.send();
    }
}
