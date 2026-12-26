import QtQuick

// Whose public holidays you see.
Rectangle {
    id: root
    signal done()

    implicitHeight: page.implicitHeight + 28
    radius: 14
    color: Theme.deep
    readonly property var found: Holidays.search(search.text).slice(0, search.text === "" ? 5 : 8)
    Component.onCompleted: {
        Holidays.learn();
        search.forceActiveFocus();
    }
    function add(code) {
        Holidays.add(code);
        search.text = "";
    }
    Column {
        id: page
        x: 14
        y: 14
        width: parent.width - 28
        spacing: 10
        Flow {
            width: parent.width
            visible: Holidays.picked.length > 0
            spacing: 6
            Repeater {
                model: Holidays.picked
                Press {
                    id: one
                    required property string modelData
                    width: name.implicitWidth + 40
                    height: 34
                    active: true
                    onClicked: Holidays.remove(modelData)
                    Label { id: name; x: 13; height: parent.height; font.pixelSize: Theme.px(13); font.weight: Font.DemiBold; color: Theme.ink; text: Holidays.nameOf(one.modelData) }
                    Icon { anchors.right: parent.right; anchors.rightMargin: 11; anchors.verticalCenter: parent.verticalCenter; name: "x"; size: 11; color: Theme.ink }
                }
            }
        }
        Rectangle {
            width: parent.width
            height: 42
            radius: 12
            color: Theme.raised
            Icon { x: 13; anchors.verticalCenter: parent.verticalCenter; name: "search"; size: 16 }
            Field {
                id: search
                x: 40
                width: parent.width - 54
                height: parent.height
                hint: "Add a country"
                onAccepted: if (text !== "" && root.found.length > 0) root.add(root.found[0])
                Keys.onEscapePressed: root.done()
            }
        }
        Flow {
            width: parent.width
            spacing: 6
            Repeater {
                model: root.found
                TextButton {
                    required property string modelData
                    height: 32
                    size: 13
                    text: Holidays.nameOf(modelData)
                    onClicked: root.add(modelData)
                }
            }
        }
        Label { visible: root.found.length === 0; color: Theme.dim; text: "No country by that name." }
        Label { width: parent.width; visible: text !== ""; wrapMode: Text.WordWrap; font.pixelSize: Theme.px(13); color: Theme.warn; text: Holidays.trouble }
        TextButton { height: 34; active: true; text: "Done"; onClicked: root.done() }
    }
}
