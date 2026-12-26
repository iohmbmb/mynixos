import QtQuick

// One setting, on the Settings page or in the panel it belongs to:
//   switch  on or off               pick   one of a few
//   text    something you type      level  a bar
Rectangle {
    id: root

    property var row: ({ kind: "", title: "" })
    readonly property var now: row.get ? row.get() : undefined
    readonly property bool changed: row.keys ? row.keys.some(k => Config.isMine(k)) : false

    visible: row.show ? row.show() : true
    implicitHeight: page.implicitHeight + 26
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
                Label { width: parent.width; text: root.row.title; font.weight: Font.DemiBold; elide: Text.ElideRight }
                Label { width: parent.width; visible: text !== ""; wrapMode: Text.WordWrap; font.pixelSize: Theme.px(13); color: Theme.dim; text: root.row.note ?? "" }
            }
            Row {
                id: side
                anchors.right: parent.right
                spacing: 10
                // Back to what config.json says, or the usual
                TextButton { visible: root.changed; height: 28; size: 13; text: "Undo"; onClicked: Config.forget(root.row.keys) }
                Toggle { visible: root.row.kind === "switch"; on: root.now === true; onFlipped: root.row.set(!root.now) }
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
                    id: choice
                    required property var modelData
                    height: 38
                    size: 13
                    width: implicitWidth + (modelData[2] ? 16 : 0)
                    active: root.now === modelData[0]
                    text: modelData[1]
                    onClicked: root.row.set(modelData[0])
                    // The colour it stands for
                    Rectangle { visible: choice.modelData[2] !== undefined; x: 10; anchors.verticalCenter: parent.verticalCenter; width: 10; height: 10; radius: 5; border.width: 1; border.color: Qt.alpha("#000000", 0.25); color: visible ? choice.modelData[2] : "transparent" }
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
            visible: root.row.kind === "text"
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
                    }
                }
            }
            TextButton {
                id: save
                anchors.right: parent.right
                height: parent.height
                visible: root.typed
                active: true
                text: "Save"
                onClicked: root.keep()
            }
        }
        Label { width: parent.width; visible: root.problem !== ""; wrapMode: Text.WordWrap; font.pixelSize: Theme.px(13); color: Theme.warn; text: root.problem }
    }

    property string problem: ""
    readonly property string shown: row.kind === "text" && now !== undefined ? String(now) : ""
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
        const r = row.check ? row.check(field.text) : { value: field.text.trim() };
        if (r.error) {
            problem = r.error;
            return;
        }
        row.set(r.value);
        reset();
    }
}
