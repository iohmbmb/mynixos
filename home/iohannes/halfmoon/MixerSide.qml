import QtQuick

// One scrolling column of the mixer, with two lists.
Flickable {
    id: root
    property string first: ""
    property var firstNodes: []
    property string firstEmpty: ""
    property string second: ""
    property var secondNodes: []
    property string secondEmpty: ""

    clip: true
    boundsBehavior: Flickable.StopAtBounds
    contentWidth: width
    contentHeight: column.implicitHeight + 22

    Column {
        id: column
        width: root.width
        spacing: 10

        Heading { text: root.first }
        Repeater {
            model: root.firstNodes
            MixerCard {
                required property var modelData
                width: column.width
                node: modelData
            }
        }
        Label {
            visible: root.firstNodes.length === 0
            width: parent.width
            wrapMode: Text.WordWrap
            text: root.firstEmpty
            color: Theme.dim
        }
        Item { width: 1; height: 6 }
        Heading { text: root.second }
        Repeater {
            model: root.secondNodes
            MixerCard {
                required property var modelData
                width: column.width
                node: modelData
            }
        }
        Label {
            visible: root.secondNodes.length === 0
            width: parent.width
            wrapMode: Text.WordWrap
            text: root.secondEmpty
            color: Theme.dim
        }
    }
}
