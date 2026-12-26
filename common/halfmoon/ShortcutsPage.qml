import QtQuick
import "lib/logic.js" as Logic

// Every shortcut in one place: keys to look up, gestures to choose.
Item {
    id: win

    readonly property bool touch: Ui.shortcutsTab === "touch"
    Component.onCompleted: Shortcuts.load()

    Heading { x: 24; y: 14; height: 40; text: "Shortcuts" }
    Row {
        x: 22
        y: 62
        spacing: 8
        TextButton { height: 40; active: !win.touch; text: "Keyboard"; onClicked: Ui.shortcutsTab = "keys" }
        TextButton { height: 40; active: win.touch; text: "Touch"; onClicked: Ui.shortcutsTab = "touch" }
    }
    Loader {
        x: 22
        y: 114
        width: parent.width - 44
        height: parent.height - y
        sourceComponent: win.touch ? gestures : keys
    }
    Component { id: gestures; GesturesPart {} }
    Component {
        id: keys
        Item {
            id: board
            readonly property var groups: Logic.shortcutGroups(Shortcuts.list, search.text)
            Rectangle {
                id: box
                width: parent.width
                height: 46
                radius: 14
                color: Theme.deep
                Icon { x: 14; anchors.verticalCenter: parent.verticalCenter; name: "search"; size: 16 }
                Field { id: search; x: 42; width: parent.width - 56; height: parent.height; hint: "What it does, or the keys" }
            }
            Flickable {
                y: 56
                width: parent.width
                height: parent.height - y
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                contentWidth: width
                contentHeight: page.implicitHeight + 24
                Column {
                    id: page
                    width: parent.width
                    spacing: 6
                    Label { visible: board.groups.length === 0; height: 40; color: Theme.dim; text: search.text !== "" ? "Nothing by that name." : "Hyprland did not list any shortcut." }
                    Repeater {
                        model: board.groups
                        Column {
                            id: group
                            required property var modelData
                            width: page.width
                            spacing: 6
                            Heading { height: 36; verticalAlignment: Text.AlignBottom; text: group.modelData.name }
                            Repeater {
                                model: group.modelData.rows
                                Rectangle {
                                    id: entry
                                    required property var modelData
                                    width: group.width
                                    height: 44
                                    radius: 12
                                    color: Theme.deep
                                    Label {
                                        x: 14
                                        width: caps.x - x - 12
                                        height: parent.height
                                        elide: Text.ElideRight
                                        text: entry.modelData.does + (entry.modelData.twice ? " (these keys are set twice)" : "")
                                        color: entry.modelData.twice ? Theme.warn : Theme.text
                                    }
                                    Row {
                                        id: caps
                                        anchors.right: parent.right
                                        anchors.rightMargin: 10
                                        anchors.verticalCenter: parent.verticalCenter
                                        spacing: 5
                                        Repeater {
                                            model: entry.modelData.keys
                                            Rectangle {
                                                id: cap
                                                required property string modelData
                                                width: Math.max(28, letters.implicitWidth + 16)
                                                height: 28
                                                radius: 8
                                                color: Theme.raised
                                                Label { id: letters; anchors.centerIn: parent; font.pixelSize: Theme.px(13); font.weight: Font.DemiBold; text: cap.modelData }
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                    Label { width: parent.width; topPadding: 8; wrapMode: Text.WordWrap; font.pixelSize: Theme.px(13); color: Theme.dim; text: "Read from Hyprland. To name one yourself, add { description = \"...\" } to its line in your Lua settings." }
                }
            }
        }
    }
}
