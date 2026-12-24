import QtQuick

// Everything the assistant remembers. You can change or delete each of them.
Item {
    id: root
    Heading { height: 26; text: "What it knows" }
    Label {
        y: 30
        width: parent.width
        wrapMode: Text.WordWrap
        font.pixelSize: Theme.px(13)
        text: "Only what you asked it to remember. " + (Shared.others.length > 0 ? "Shared between your computers, like your events." : "It stays on this computer.") + (Ollama.mayLook ? "" : " The cloud model you use now does not get it.")
        color: Theme.dim
    }
    ListView {
        id: rows
        y: 76
        width: parent.width
        height: parent.height - y - 60
        clip: true
        spacing: 6
        boundsBehavior: Flickable.StopAtBounds
        model: Memory.list
        delegate: Rectangle {
            id: one
            required property var modelData
            width: ListView.view.width
            height: Math.max(46, words.implicitHeight + 24)
            radius: 14
            color: Theme.deep
            TextEdit {
                id: words
                x: 14
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width - 62
                wrapMode: TextEdit.Wrap
                textFormat: TextEdit.PlainText
                selectByMouse: true
                text: one.modelData.text
                color: Theme.text
                selectionColor: Theme.accent
                selectedTextColor: Theme.ink
                font.family: Config.font
                font.pixelSize: Theme.px(14)
                // Kept when you leave the line or press Enter.
                onActiveFocusChanged: if (!activeFocus && text.trim() !== one.modelData.text) Memory.change(one.modelData.id, text)
                Keys.onReturnPressed: focus = false
            }
            IconButton { anchors.right: parent.right; anchors.rightMargin: 6; anchors.verticalCenter: parent.verticalCenter; icon: "x"; iconSize: 13; onClicked: Memory.remove(one.modelData.id) }
        }
    }
    Label { y: 84; visible: rows.count === 0; width: parent.width; wrapMode: Text.WordWrap; text: "Nothing yet. Tell it \"Remember that...\", or write it below."; color: Theme.dim }
    Rectangle {
        anchors.bottom: parent.bottom
        width: parent.width
        height: 46
        radius: 14
        color: Theme.deep
        Field {
            id: fresh
            x: 14
            width: parent.width - 28
            height: parent.height
            maximumLength: 200
            hint: "Add something, then Enter"
            onAccepted: {
                const no = Memory.refuse(text);
                if (no !== "") {
                    warning.text = no.charAt(0).toUpperCase() + no.slice(1) + ".";
                    return;
                }
                warning.text = "";
                Memory.add(text);
                text = "";
            }
        }
    }
    Label { id: warning; anchors.bottom: parent.bottom; anchors.bottomMargin: 50; width: parent.width; visible: text !== ""; wrapMode: Text.WordWrap; font.pixelSize: Theme.px(13); color: Theme.warn }
}
