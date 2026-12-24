import QtQuick

// Your routines: start, look inside, take a step out, delete.
Item {
    id: root
    property string open: ""
    property string deleting: ""
    Heading { height: 26; text: "Your routines" }
    Label {
        y: 30
        width: parent.width
        wrapMode: Text.WordWrap
        font.pixelSize: Theme.px(13)
        text: "Describe one in the chat, or keep what is open right now. Start them here, or by name in the quick question box."
        color: Theme.dim
    }
    Flickable {
        y: 76
        width: parent.width
        height: parent.height - y - 60
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        contentWidth: width
        contentHeight: rows.implicitHeight
        Column {
            id: rows
            width: parent.width
            spacing: 8
            Label { visible: Routines.list.length === 0; width: parent.width; wrapMode: Text.WordWrap; text: "None yet. For example: \"Make a routine called work: Firefox on workspace 1, a terminal on 2, and silent mode\"."; color: Theme.dim }
            Repeater {
                model: Routines.list
                Rectangle {
                    id: one
                    required property var modelData
                    readonly property bool wide: root.open === modelData.name
                    width: rows.width
                    height: inside.implicitHeight + 20
                    radius: 16
                    color: Theme.deep
                    Column {
                        id: inside
                        x: 12
                        y: 10
                        width: parent.width - 24
                        spacing: 6
                        Item {
                            width: parent.width
                            height: 34
                            Press {
                                width: buttons.x - 6
                                height: 34
                                onClicked: root.open = one.wide ? "" : one.modelData.name
                                Icon { x: 4; anchors.verticalCenter: parent.verticalCenter; name: "down"; size: 13; rotation: one.wide ? 0 : -90; color: Theme.dim }
                                Label { x: 26; width: parent.width - 30; height: parent.height; font.pixelSize: Theme.px(15); font.weight: Font.Bold; text: one.modelData.name; elide: Text.ElideRight }
                            }
                            Row {
                                id: buttons
                                x: parent.width - width
                                spacing: 6
                                TextButton { height: 34; size: 13; text: Routines.running === one.modelData.name ? "Starting..." : "Start"; active: true; onClicked: Routines.run(one.modelData.name) }
                                TextButton {
                                    height: 34
                                    size: 13
                                    text: root.deleting === one.modelData.name ? "Sure?" : "Delete"
                                    onClicked: {
                                        if (root.deleting === one.modelData.name)
                                            Routines.remove(one.modelData.name);
                                        root.deleting = root.deleting === one.modelData.name ? "" : one.modelData.name;
                                    }
                                }
                            }
                        }
                        Repeater {
                            model: one.wide ? one.modelData.steps : []
                            Item {
                                id: step
                                required property int index
                                required property var modelData
                                width: inside.width
                                height: 30
                                Label { x: 26; width: parent.width - 66; height: parent.height; font.pixelSize: Theme.px(13); text: Routines.words([step.modelData])[0]; color: Theme.dim; elide: Text.ElideRight }
                                IconButton {
                                    anchors.right: parent.right
                                    width: 28
                                    height: 28
                                    icon: "x"
                                    iconSize: 11
                                    onClicked: {
                                        const rest = one.modelData.steps.filter((s, i) => i !== step.index);
                                        if (rest.length > 0)
                                            Routines.save(one.modelData.name, rest);
                                        else
                                            Routines.remove(one.modelData.name);
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
    Label { id: warning; anchors.bottom: parent.bottom; anchors.bottomMargin: 50; width: parent.width; visible: text !== ""; font.pixelSize: Theme.px(13); color: Theme.warn }
    Rectangle {
        anchors.bottom: parent.bottom
        width: parent.width - 136
        height: 46
        radius: 14
        color: Theme.deep
        Field { id: fresh; x: 14; width: parent.width - 28; height: parent.height; maximumLength: 30; hint: "Name, such as Work"; onAccepted: root.keep() }
    }
    TextButton { anchors.right: parent.right; anchors.bottom: parent.bottom; width: 128; height: 46; size: 13; active: fresh.text.trim() !== ""; text: "Keep what is open"; onClicked: root.keep() }
    function keep() {
        if (fresh.text.trim() === "") {
            fresh.forceActiveFocus();
            return;
        }
        warning.text = Routines.capture(fresh.text) ? "" : "No app is open.";
        if (warning.text === "") {
            open = fresh.text.trim();
            fresh.text = "";
        }
    }
}
