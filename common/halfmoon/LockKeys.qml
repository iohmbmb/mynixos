import QtQuick

// The lock screen's own keyboard, for tablet mode: nothing else may draw over a
// locked screen. It types the characters it shows, whatever your layout is.
Column {
    id: root
    property var lock
    property string page: "abc"        // abc, 123 or accents
    property bool big: false
    readonly property var pages: ({
        abc: ["1234567890", "qwertyuiop", "asdfghjkl", "zxcvbnm"],
        "123": ["1234567890", "!@#$%^&*()", "-_=+[]{}\\|", ";:'\",.<>/?`~"],
        accents: ["àâäáãåæ", "éèêëçñß", "îïíìôöóòõøœ", "ùûüúÿ€£§°µ"]
    })
    spacing: 6

    function put(c) {
        lock.edit(lock.typed + c);
        big = false;
    }
    component Key: Press {
        id: key
        property string text: ""
        height: 50
        radius: 11
        idle: Theme.raised
        Label { anchors.centerIn: parent; text: key.text; color: key.ink; font.pixelSize: Theme.px(17) }
    }
    Repeater {
        model: root.pages[root.page]
        Row {
            id: line
            required property string modelData
            anchors.horizontalCenter: parent?.horizontalCenter
            spacing: 6
            Repeater {
                model: line.modelData.split("")
                Key {
                    required property string modelData
                    width: Math.min(76, (root.width - 11 * 6) / 12)
                    text: root.big ? modelData.toUpperCase() : modelData
                    onClicked: root.put(text)
                }
            }
        }
    }
    Row {
        anchors.horizontalCenter: parent.horizontalCenter
        spacing: 6
        Key { width: 76; text: "Shift"; active: root.big; onClicked: root.big = !root.big }
        Key { width: 76; text: root.page === "123" ? "abc" : "#+="; onClicked: root.page = root.page === "123" ? "abc" : "123" }
        Key { width: 60; text: root.page === "accents" ? "abc" : "é"; onClicked: root.page = root.page === "accents" ? "abc" : "accents" }
        Key { width: Math.max(80, root.width - 540); text: "Space"; onClicked: root.put(" ") }
        Key { width: 100; text: "Delete"; onClicked: root.lock.edit(Array.from(root.lock.typed).slice(0, -1).join("")) }
        Key { width: 110; text: "Open"; active: true; onClicked: root.lock.submit() }
    }
}
