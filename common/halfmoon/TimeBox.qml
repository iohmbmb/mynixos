import QtQuick
import "lib/logic.js" as Logic

// A time of day in minutes: type it, step it by 15 minutes, or scroll over it.
Rectangle {
    id: root
    property int at: 0
    signal moved(int minutes)

    implicitHeight: 42
    radius: 12
    color: Theme.raised
    border.width: field.activeFocus ? 2 : 0
    border.color: Theme.accent
    readonly property string words: Agenda.clock(at % 1440)
    onWordsChanged: field.text = words

    IconButton { anchors.verticalCenter: parent.verticalCenter; width: 28; height: 34; icon: "minus"; iconSize: 12; onClicked: root.moved(root.at - 15) }
    Field {
        id: field
        x: 28
        width: parent.width - 56
        height: parent.height
        horizontalAlignment: TextInput.AlignHCenter
        font.family: Config.mono
        font.pixelSize: Theme.px(14)
        maximumLength: 9
        text: root.words
        onActiveFocusChanged: if (activeFocus) selectAll(); else root.take()
        onAccepted: focus = false
        Keys.onUpPressed: root.moved(root.at + 15)
        Keys.onDownPressed: root.moved(root.at - 15)
    }
    IconButton { anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; width: 28; height: 34; icon: "plus"; iconSize: 12; onClicked: root.moved(root.at + 15) }
    Scroll { onStep: direction => root.moved(root.at + direction * 15) }
    function take() {
        const m = Logic.readTime(field.text);
        if (m >= 0 && m !== at % 1440)
            moved(m);
        field.text = words;
    }
}
