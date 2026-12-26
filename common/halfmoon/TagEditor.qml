import QtQuick

// The name and colour of one tag.
Rectangle {
    id: root
    property string tag: ""
    signal done()
    readonly property var it: Agenda.tagOf(tag)

    implicitHeight: page.implicitHeight + 28
    radius: 14
    color: Theme.deep
    function keep() {
        Agenda.changeTag(tag, { name: name.text });
        done();
    }
    onTagChanged: fill()
    Component.onCompleted: fill()
    function fill() {
        name.text = it.name;
        name.forceActiveFocus();
        name.selectAll();
    }
    Column {
        id: page
        x: 14
        y: 14
        width: parent.width - 28
        spacing: 10
        Rectangle {
            width: parent.width
            height: 42
            radius: 12
            color: Theme.raised
            Rectangle { x: 14; anchors.verticalCenter: parent.verticalCenter; width: 12; height: 12; radius: 6; color: Agenda.shade(root.it.colour) }
            Field {
                id: name
                x: 36
                width: parent.width - 50
                height: parent.height
                maximumLength: 24
                hint: "Name of the tag"
                onAccepted: root.keep()
                Keys.onEscapePressed: root.done()
            }
        }
        Flow {
            width: parent.width
            spacing: 4
            Repeater {
                model: 8
                Press {
                    id: dot
                    required property int index
                    width: 28
                    height: 34
                    onClicked: Agenda.changeTag(root.tag, { colour: index, name: name.text })
                    Rectangle {
                        anchors.centerIn: parent
                        width: 26
                        height: 26
                        radius: 13
                        color: "transparent"
                        border.width: root.it.colour === dot.index ? 2 : 0
                        border.color: Theme.text
                        Rectangle { anchors.centerIn: parent; width: 18; height: 18; radius: 9; color: Agenda.shade(dot.index) }
                    }
                }
            }
        }
        Row {
            spacing: 6
            TextButton { height: 34; active: true; text: "Done"; onClicked: root.keep() }
            // Its events go to your first tag, which is always there.
            TextButton {
                height: 34
                visible: root.tag !== "mine"
                idle: "transparent"
                text: "Delete"
                onClicked: {
                    Agenda.removeTag(root.tag);
                    root.done();
                }
            }
        }
    }
}
