import QtQuick

// The last page: the paper is over, until tomorrow.
Column {
    id: root
    signal go()
    signal close()
    spacing: 14

    MoonPhase { anchors.horizontalCenter: parent.horizontalCenter; size: 170; share: News.share }
    Label {
        anchors.horizontalCenter: parent.horizontalCenter
        font.pixelSize: Theme.px(26)
        font.weight: Font.Bold
        text: News.left === 0 ? "That's all for today" : News.left === 1 ? "One story left" : News.left + " stories left"
    }
    Label {
        width: parent.width
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.Wrap
        color: Theme.dim
        text: News.left === 0 ? "The next paper comes tomorrow at " + Agenda.clock(News.at) + ", and nothing more is added until then." : "Read them, or leave them. Nothing piles up: tomorrow brings a new paper."
    }
    Label {
        visible: News.following.length > 0
        width: parent.width
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.Wrap
        text: "You follow " + News.following.length + (News.following.length === 1 ? " story. " : " stories. ") + "What is new about " + (News.following.length === 1 ? "it" : "them") + " comes first."
    }
    TextButton { anchors.horizontalCenter: parent.horizontalCenter; active: true; text: News.left === 0 ? "Close" : "Go on"; onClicked: News.left === 0 ? root.close() : root.go() }
}
